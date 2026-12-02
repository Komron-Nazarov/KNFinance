package main

import (
	"context"
	"database/sql"
	_ "embed"
	"encoding/json"
	"errors"
	"io"
	"log"
	"net/http"
	"os"
	"regexp"
	"time"

	_ "github.com/lib/pq"
)

//go:embed 001_ledger.sql
var schema string

// Seed and iOS share the same resource in the Docker build context.
type Operation struct {
	ID        string    `json:"id"`
	Sender    string    `json:"sender"`
	Recipient string    `json:"recipient"`
	Amount    int64     `json:"amount"`
	Title     string    `json:"title"`
	Date      time.Time `json:"date"`
}
type Transfer struct {
	ID        string `json:"id"`
	Sender    string `json:"sender"`
	Recipient string `json:"recipient"`
	Amount    int64  `json:"amount"`
}

func profile(p string) bool { return p == "komron" || p == "somon" }

var uuid = regexp.MustCompile("(?i)^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")

const columns = "id,sender,recipient,amount,title,booked_at"

func book(ctx context.Context, tx *sql.Tx, op Operation) error {
	result, err := tx.ExecContext(ctx, "INSERT INTO operations ("+columns+") VALUES ($1,$2,$3,$4,$5,$6) ON CONFLICT DO NOTHING", op.ID, op.Sender, op.Recipient, op.Amount, op.Title, op.Date)
	if err != nil {
		return err
	}
	n, err := result.RowsAffected()
	if err != nil || n == 0 {
		return err
	}
	_, err = tx.ExecContext(ctx, "UPDATE accounts SET balance=balance + CASE WHEN id=$1 THEN -$3::bigint ELSE $3::bigint END WHERE id IN ($1,$2)", op.Sender, op.Recipient, op.Amount)
	return err
}
func initialize(db *sql.DB, seed []byte) error {
	var ops []Operation
	if err := json.Unmarshal(seed, &ops); err != nil {
		return err
	}
	ctx := context.Background()
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()
	if _, err = tx.Exec("SELECT pg_advisory_xact_lock(217615)"); err != nil {
		return err
	}
	if _, err = tx.Exec(schema); err != nil {
		return err
	}
	if _, err = tx.Exec("INSERT INTO accounts(id) VALUES ('komron'),('somon') ON CONFLICT DO NOTHING"); err != nil {
		return err
	}
	for _, op := range ops {
		if err = book(ctx, tx, op); err != nil {
			return err
		}
	}
	return tx.Commit()
}

type failure struct {
	code    int
	message string
}

func (f failure) Error() string { return f.message }

type service struct{ db *sql.DB }

func (s service) transfer(ctx context.Context, p string, t Transfer) (Operation, error) {
	var op Operation
	if p != t.Sender || !profile(p) {
		return op, failure{403, "Счёт принадлежит другому профилю."}
	}
	if !uuid.MatchString(t.ID) || t.Amount <= 0 || !profile(t.Recipient) || p == t.Recipient {
		return op, failure{400, "Недопустимые параметры перевода."}
	}
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return op, err
	}
	defer tx.Rollback()
	// Both demo accounts participate in every transfer. Always lock in the same order.
	rows, err := tx.QueryContext(ctx, "SELECT id,balance FROM accounts ORDER BY id FOR UPDATE")
	if err != nil {
		return op, err
	}
	var available int64
	for rows.Next() {
		var id string
		var b int64
		if err = rows.Scan(&id, &b); err != nil {
			rows.Close()
			return op, err
		}
		if id == p {
			available = b
		}
	}
	if err = rows.Err(); err != nil {
		return op, err
	}
	rows.Close()
	err = tx.QueryRowContext(ctx, "SELECT "+columns+" FROM operations WHERE id=$1", t.ID).Scan(&op.ID, &op.Sender, &op.Recipient, &op.Amount, &op.Title, &op.Date)
	conflict := failure{409, "Этот идентификатор уже использован с другими параметрами."}
	if err == nil {
		if op.Sender != p || op.Recipient != t.Recipient || op.Amount != t.Amount {
			return Operation{}, conflict
		}
		return op, nil
	}
	if !errors.Is(err, sql.ErrNoRows) {
		return op, err
	}
	var previous Transfer
	err = tx.QueryRowContext(ctx, "SELECT id,sender,recipient,amount FROM declined WHERE id=$1", t.ID).Scan(&previous.ID, &previous.Sender, &previous.Recipient, &previous.Amount)
	insufficient := failure{422, "Недостаточно средств."}
	if err == nil {
		if previous != t {
			return op, conflict
		}
		return op, insufficient
	}
	if !errors.Is(err, sql.ErrNoRows) {
		return op, err
	}
	if available < t.Amount {
		if _, err = tx.ExecContext(ctx, "INSERT INTO declined VALUES ($1,$2,$3,$4)", t.ID, p, t.Recipient, t.Amount); err != nil {
			return op, err
		}
		if err = tx.Commit(); err != nil {
			return op, err
		}
		return op, insufficient
	}
	op = Operation{t.ID, p, t.Recipient, t.Amount, "Перевод", time.Now().UTC().Truncate(time.Second)}
	if err = book(ctx, tx, op); err != nil {
		return op, err
	}
	return op, tx.Commit()
}
func (s service) serve(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	p := r.Header.Get("X-Demo-Profile")
	var data any
	var err error
	switch {
	case !profile(p):
		err = failure{403, "Выберите демопрофиль."}
	case r.Method == "POST" && r.URL.Path == "/transfers":
		var t Transfer
		reader := json.NewDecoder(http.MaxBytesReader(w, r.Body, 2048))
		reader.DisallowUnknownFields()
		if reader.Decode(&t) != nil || reader.Decode(new(any)) != io.EOF {
			err = failure{400, "Некорректный запрос."}
		} else {
			data, err = s.transfer(r.Context(), p, t)
		}
	case r.Method == "GET" && r.URL.Path == "/history":
		var rows *sql.Rows
		rows, err = s.db.QueryContext(r.Context(), "SELECT "+columns+" FROM operations WHERE sender=$1 OR recipient=$1 ORDER BY booked_at DESC,id", p)
		if err == nil {
			defer rows.Close()
			ops := []Operation{}
			for rows.Next() {
				var op Operation
				err = rows.Scan(&op.ID, &op.Sender, &op.Recipient, &op.Amount, &op.Title, &op.Date)
				if err != nil {
					break
				}
				ops = append(ops, op)
			}
			if err == nil {
				err = rows.Err()
			}
			data = ops
		}
	default:
		err = failure{404, "Маршрут не найден."}
	}
	if err != nil {
		var f failure
		if !errors.As(err, &f) {
			log.Print(err)
			f = failure{500, "Сервис временно недоступен."}
		}
		w.WriteHeader(f.code)
		data = map[string]string{"message": f.message}
	}
	json.NewEncoder(w).Encode(data)
}
func main() {
	db, err := sql.Open("postgres", os.Getenv("DATABASE_URL"))
	if err != nil {
		log.Fatal(err)
	}
	seed, err := os.ReadFile("seed.json")
	if err != nil {
		log.Fatal(err)
	}
	if err = initialize(db, seed); err != nil {
		log.Fatal(err)
	}
	srv := http.Server{Addr: ":8080", Handler: http.HandlerFunc(service{db}.serve), ReadHeaderTimeout: 5 * time.Second}
	log.Fatal(srv.ListenAndServe())
}
