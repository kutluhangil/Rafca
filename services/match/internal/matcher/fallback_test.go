package matcher_test

import (
	"context"
	"errors"
	"testing"

	"github.com/kutluhangil/rafca/services/match/internal/catalog"
	"github.com/kutluhangil/rafca/services/match/internal/matcher"
)

type stubFallback struct {
	books []catalog.Book
	err   error
	calls int
}

func (s *stubFallback) Lookup(_ context.Context, _, _ string) ([]catalog.Book, error) {
	s.calls++
	return s.books, s.err
}

func TestChainFallbackSkipsFailedProviderAndReturnsNextMatch(t *testing.T) {
	quota429 := &stubFallback{err: errors.New("429 quota exceeded")}
	openLibrary := &stubFallback{
		books: []catalog.Book{{OLKey: "/works/OL1W", Title: "Tutunamayanlar", Authors: []string{"Oğuz Atay"}}},
	}

	chain := matcher.NewChainFallback(nil, quota429, openLibrary)
	books, err := chain.Lookup(context.Background(), "tutunamayanlar", "tur")
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if quota429.calls != 1 || openLibrary.calls != 1 {
		t.Fatalf("calls = (%d, %d), want (1, 1)", quota429.calls, openLibrary.calls)
	}
	if len(books) != 1 || books[0].Title != "Tutunamayanlar" {
		t.Fatalf("unexpected books: %+v", books)
	}
}
