package main

import (
	"context"
	"database/sql"
	"fmt"
	"net/url"
	"os"
	"testing"
	"time"
)

func TestLedger(t *testing.T) {
	// Each run owns a separate schema, including when other demos are live.
	raw := os.Getenv("DATABASE_URL")
	admin, err := sql.Open("postgres", raw)
	if err != nil {
		t.Fatal(err)
	}
	defer admin.Close()
	schemaName := fmt.Sprintf("test_%d", time.Now().UnixNano())
	if _, err = admin.Exec("CREATE SCHEMA " + schemaName); err != nil {
		t.Fatal(err)
	}
	defer admin.Exec("DROP SCHEMA " + schemaName + " CASCADE")
	u, err := url.Parse(raw)
	if err != nil {
		t.Fatal(err)
	}
	q := u.Query()
	q.Set("search_path", schemaName)
	u.RawQuery = q.Encode()
	db, err := sql.Open("postgres", u.String())
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	seed, err := os.ReadFile("seed.json")
	if err != nil {
		t.Fatal(err)
	}
	initDB := func() {
		t.Helper()
		if err := initialize(db, seed); err != nil {
			t.Fatal(err)
		}
	}
	initDB()
	s := service{db}
	ctx := context.Background()
	balances := func(a, b, n int) {
		t.Helper()
		var aa, bb, nn int
		err := db.QueryRow("SELECT (SELECT balance FROM accounts WHERE id='komron'),(SELECT balance FROM accounts WHERE id='somon'),count(*) FROM operations").Scan(&aa, &bb, &nn)
		if err != nil || aa != a || bb != b || nn != n {
			t.Fatalf("balances %d %d count %d: %v", aa, bb, nn, err)
		}
	}
	balances(248000, 53000, 5)
	req := Transfer{"00000000-0000-4000-8000-000000000001", "komron", "somon", 12000}
	results := make(chan error, 2)
	for i := 0; i < 2; i++ {
		go func() { _, e := s.transfer(ctx, "komron", req); results <- e }()
	}
	for i := 0; i < 2; i++ {
		if e := <-results; e != nil {
			t.Fatal(e)
		}
	}
	initDB()
	balances(236000, 65000, 6)
	// Discard the first response, then replay the exact persisted request.
	op, e := s.transfer(ctx, "komron", req)
	if e != nil || op.ID != req.ID {
		t.Fatal(op, e)
	}
	assertCode := func(e error, code int) {
		t.Helper()
		if f, ok := e.(failure); !ok || f.code != code {
			t.Fatalf("want %d got %v", code, e)
		}
	}
	req.Amount = 1
	_, e = s.transfer(ctx, "komron", req)
	assertCode(e, 409)
	req.ID = "00000000-0000-4000-8000-000000000002"
	_, e = s.transfer(ctx, "somon", req)
	assertCode(e, 403)
	_, e = s.transfer(ctx, "komron", req)
	if e != nil {
		t.Fatal(e)
	}
	balances(235999, 65001, 7)
	req.Amount = 200000
	for i := 3; i <= 4; i++ {
		r := req
		r.ID = fmt.Sprintf("00000000-0000-4000-8000-%012d", i)
		go func() { _, e := s.transfer(ctx, "komron", r); results <- e }()
	}
	a, b := <-results, <-results
	if a == nil {
		assertCode(b, 422)
	} else {
		assertCode(a, 422)
		if b != nil {
			t.Fatal(b)
		}
	}
	initDB()
	balances(35999, 265001, 8)
}
