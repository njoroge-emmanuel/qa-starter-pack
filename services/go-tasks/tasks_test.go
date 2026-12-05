// UNIT TESTS: test one function at a time, with no network, database or server.
// Run: make test-unit   (or: cd services/go-tasks && go test -run 'TestValidate|TestStore' ./...)
package main

import (
	"strings"
	"sync"
	"testing"
)

func TestValidate(t *testing.T) {
	// Table-driven tests: the standard Go pattern. Add a row for every new rule or bug.
	tests := []struct {
		name         string
		in           NewTask
		wantErr      error
		wantTitle    string
		wantPriority string
	}{
		{"valid task", NewTask{"Write tests", "high"}, nil, "Write tests", "high"},
		{"priority defaults to medium", NewTask{"Write tests", ""}, nil, "Write tests", "medium"},
		{"priority is case-insensitive", NewTask{"Write tests", "HIGH"}, nil, "Write tests", "high"},
		{"title is trimmed", NewTask{"  Write tests  ", "low"}, nil, "Write tests", "low"},
		{"empty title", NewTask{"", "low"}, ErrTitleRequired, "", ""},
		{"spaces-only title", NewTask{"   ", "low"}, ErrTitleRequired, "", ""},
		{"title at limit (200)", NewTask{strings.Repeat("a", 200), "low"}, nil, strings.Repeat("a", 200), "low"},
		{"title over limit (201)", NewTask{strings.Repeat("a", 201), "low"}, ErrTitleTooLong, "", ""},
		{"multi-byte characters count as one", NewTask{strings.Repeat("é", 200), "low"}, nil, strings.Repeat("é", 200), "low"},
		{"unknown priority", NewTask{"Write tests", "urgent"}, ErrInvalidPriority, "", ""},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got, err := Validate(tc.in)
			if err != tc.wantErr {
				t.Fatalf("error: got %v, want %v", err, tc.wantErr)
			}
			if tc.wantErr != nil {
				return
			}
			if got.Title != tc.wantTitle {
				t.Errorf("title: got %q, want %q", got.Title, tc.wantTitle)
			}
			if got.Priority != tc.wantPriority {
				t.Errorf("priority: got %q, want %q", got.Priority, tc.wantPriority)
			}
		})
	}
}

func TestStoreCreateAndGet(t *testing.T) {
	s := NewStore()
	created := s.Create(NewTask{"First", "low"})

	if created.ID != 1 || created.Done {
		t.Fatalf("unexpected task: %+v", created)
	}
	got, ok := s.Get(1)
	if !ok || got != created {
		t.Fatalf("Get(1) = %+v, %v; want %+v, true", got, ok, created)
	}
	if _, ok := s.Get(99); ok {
		t.Fatal("Get(99) should not find a task")
	}
}

func TestStoreListKeepsOrder(t *testing.T) {
	s := NewStore()
	s.Create(NewTask{"A", "low"})
	s.Create(NewTask{"B", "low"})
	list := s.List()
	if len(list) != 2 || list[0].Title != "A" || list[1].Title != "B" {
		t.Fatalf("List() = %+v", list)
	}
}

// Run with -race (make test-unit does) to catch data races.
func TestStoreIsSafeForConcurrentUse(t *testing.T) {
	s := NewStore()
	var wg sync.WaitGroup
	for i := 0; i < 100; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			s.Create(NewTask{"Parallel", "low"})
		}()
	}
	wg.Wait()
	if n := len(s.List()); n != 100 {
		t.Fatalf("got %d tasks, want 100", n)
	}
}
