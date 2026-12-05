// BACKEND TESTS: test the service from the inside, through its real HTTP handlers,
// without starting a network server (httptest records the response in memory).
// Run: make test-backend   (or: cd services/go-tasks && go test -run TestServer ./...)
package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func do(t *testing.T, h http.Handler, method, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	req := httptest.NewRequest(method, path, strings.NewReader(body))
	req.Header.Set("Content-Type", "application/json")
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

func TestServerHealth(t *testing.T) {
	rec := do(t, NewServer(NewStore()), "GET", "/health", "")
	if rec.Code != http.StatusOK {
		t.Fatalf("status %d", rec.Code)
	}
}

func TestServerCreateThenFetch(t *testing.T) {
	h := NewServer(NewStore())

	rec := do(t, h, "POST", "/tasks", `{"title":"Ship it","priority":"high"}`)
	if rec.Code != http.StatusCreated {
		t.Fatalf("create: status %d, body %s", rec.Code, rec.Body)
	}
	var created Task
	if err := json.Unmarshal(rec.Body.Bytes(), &created); err != nil {
		t.Fatal(err)
	}

	rec = do(t, h, "GET", "/tasks/1", "")
	if rec.Code != http.StatusOK {
		t.Fatalf("fetch: status %d", rec.Code)
	}
	var fetched Task
	_ = json.Unmarshal(rec.Body.Bytes(), &fetched)
	if fetched != created {
		t.Fatalf("fetched %+v, created %+v", fetched, created)
	}
}

func TestServerRejectsBadInput(t *testing.T) {
	h := NewServer(NewStore())
	cases := []struct {
		name, method, path, body string
		wantStatus               int
	}{
		{"empty body", "POST", "/tasks", "", http.StatusBadRequest},
		{"broken JSON", "POST", "/tasks", `{"title":`, http.StatusBadRequest},
		{"unknown field", "POST", "/tasks", `{"title":"x","admin":true}`, http.StatusBadRequest},
		{"missing title", "POST", "/tasks", `{"priority":"low"}`, http.StatusBadRequest},
		{"bad priority", "POST", "/tasks", `{"title":"x","priority":"urgent"}`, http.StatusBadRequest},
		{"non-numeric id", "GET", "/tasks/abc", "", http.StatusBadRequest},
		{"zero id", "GET", "/tasks/0", "", http.StatusBadRequest},
		{"missing task", "GET", "/tasks/999", "", http.StatusNotFound},
		{"wrong method", "DELETE", "/tasks/1", "", http.StatusMethodNotAllowed},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			rec := do(t, h, tc.method, tc.path, tc.body)
			if rec.Code != tc.wantStatus {
				t.Fatalf("status %d, want %d (body %s)", rec.Code, tc.wantStatus, rec.Body)
			}
		})
	}
}

func TestServerRejectsHugeBody(t *testing.T) {
	big := `{"title":"` + strings.Repeat("a", 2<<20) + `"}`
	rec := do(t, NewServer(NewStore()), "POST", "/tasks", big)
	if rec.Code != http.StatusRequestEntityTooLarge {
		t.Fatalf("status %d, want 413", rec.Code)
	}
}

func TestServerSendsSecurityHeaders(t *testing.T) {
	rec := do(t, NewServer(NewStore()), "GET", "/health", "")
	for _, header := range []string{"X-Content-Type-Options", "X-Frame-Options", "Content-Security-Policy", "Cross-Origin-Resource-Policy"} {
		if rec.Header().Get(header) == "" {
			t.Errorf("missing header %s", header)
		}
	}
}
