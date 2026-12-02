CREATE TABLE IF NOT EXISTS accounts (
    id text PRIMARY KEY,
    balance bigint NOT NULL DEFAULT 0 CHECK (balance >= 0)
);
CREATE TABLE IF NOT EXISTS operations (
    id text PRIMARY KEY,
    sender text NOT NULL,
    recipient text NOT NULL CHECK (recipient <> sender),
    amount bigint NOT NULL CHECK (amount > 0),
    title text NOT NULL,
    booked_at timestamptz NOT NULL
);
CREATE TABLE IF NOT EXISTS declined (
    id text PRIMARY KEY,
    sender text NOT NULL,
    recipient text NOT NULL,
    amount bigint NOT NULL
);
