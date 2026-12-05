// Package main is a tiny Tasks API used as the system under test.
// tasks.go holds the business rules (validation) and an in-memory store.
// These are tested by unit tests in tasks_test.go.
package main

import (
	"errors"
	"strings"
	"sync"
	"unicode/utf8"
)

const MaxTitleLength = 200

var ValidPriorities = map[string]bool{"low": true, "medium": true, "high": true}

var (
	ErrTitleRequired   = errors.New("title is required")
	ErrTitleTooLong    = errors.New("title must be 200 characters or fewer")
	ErrInvalidPriority = errors.New("priority must be one of: low, medium, high")
)

type Task struct {
	ID       int    `json:"id"`
	Title    string `json:"title"`
	Priority string `json:"priority"`
	Done     bool   `json:"done"`
}

type NewTask struct {
	Title    string `json:"title"`
	Priority string `json:"priority"`
}

// Validate checks a new task and fills in defaults. It trims the title and
// defaults priority to "medium" when it is empty.
func Validate(in NewTask) (NewTask, error) {
	in.Title = strings.TrimSpace(in.Title)
	if in.Title == "" {
		return in, ErrTitleRequired
	}
	if utf8.RuneCountInString(in.Title) > MaxTitleLength {
		return in, ErrTitleTooLong
	}
	if in.Priority == "" {
		in.Priority = "medium"
	}
	in.Priority = strings.ToLower(in.Priority)
	if !ValidPriorities[in.Priority] {
		return in, ErrInvalidPriority
	}
	return in, nil
}

// Store is a concurrency-safe in-memory task store.
type Store struct {
	mu     sync.RWMutex
	nextID int
	tasks  map[int]Task
}

func NewStore() *Store {
	return &Store{nextID: 1, tasks: map[int]Task{}}
}

func (s *Store) Create(in NewTask) Task {
	s.mu.Lock()
	defer s.mu.Unlock()
	t := Task{ID: s.nextID, Title: in.Title, Priority: in.Priority}
	s.tasks[t.ID] = t
	s.nextID++
	return t
}

func (s *Store) Get(id int) (Task, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	t, ok := s.tasks[id]
	return t, ok
}

func (s *Store) List() []Task {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]Task, 0, len(s.tasks))
	for id := 1; id < s.nextID; id++ {
		if t, ok := s.tasks[id]; ok {
			out = append(out, t)
		}
	}
	return out
}
