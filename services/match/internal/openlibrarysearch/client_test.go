package openlibrarysearch_test

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/kutluhangil/rafca/services/match/internal/openlibrarysearch"
)

func TestLookupProjectsOpenLibraryDocs(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if got := r.URL.Query().Get("q"); got != "tutunamayanlar oguz atay" {
			t.Errorf("q = %q, want tutunamayanlar oguz atay", got)
		}
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{
			"docs": [
				{
					"key": "/works/OL12811494W",
					"title": "Tutunamayanlar",
					"author_name": ["Oğuz Atay"],
					"publisher": ["İletişim Yayınları"],
					"first_publish_year": 1972,
					"language": ["eng", "tur"],
					"isbn": ["9754700117", "9789754700114"],
					"cover_i": 8730101
				}
			]
		}`))
	}))
	defer server.Close()

	client := openlibrarysearch.New(openlibrarysearch.Options{Endpoint: server.URL})
	books, err := client.Lookup(context.Background(), "tutunamayanlar oguz atay", "tur")
	if err != nil {
		t.Fatalf("Lookup returned error: %v", err)
	}
	if len(books) != 1 {
		t.Fatalf("got %d books, want 1", len(books))
	}
	book := books[0]
	if book.OLKey != "/works/OL12811494W" {
		t.Errorf("OLKey = %q", book.OLKey)
	}
	if book.ISBN13 != "9789754700114" {
		t.Errorf("ISBN13 = %q", book.ISBN13)
	}
	if book.Language != "tur" {
		t.Errorf("Language = %q, want tur", book.Language)
	}
	if book.CoverURL != "https://covers.openlibrary.org/b/id/8730101-M.jpg" {
		t.Errorf("CoverURL = %q", book.CoverURL)
	}
}
