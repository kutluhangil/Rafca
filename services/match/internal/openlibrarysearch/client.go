// Package openlibrarysearch implements a keyless fallback tier backed by
// Open Library's public Search API (https://openlibrary.org/search.json).
package openlibrarysearch

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/kutluhangil/rafca/services/match/internal/catalog"
)

// DefaultEndpoint is Open Library's public search endpoint.
const DefaultEndpoint = "https://openlibrary.org/search.json"

// Client queries Open Library Search API and projects hits onto books_index rows.
type Client struct {
	endpoint string
	http     *http.Client
	maxItems int
}

// Options configure a Client.
type Options struct {
	Endpoint string
	Timeout  time.Duration
	MaxItems int
}

// New builds an Open Library search client.
func New(options Options) *Client {
	endpoint := options.Endpoint
	if endpoint == "" {
		endpoint = DefaultEndpoint
	}
	timeout := options.Timeout
	if timeout == 0 {
		timeout = 6 * time.Second
	}
	maxItems := options.MaxItems
	if maxItems == 0 {
		maxItems = 5
	}
	return &Client{
		endpoint: endpoint,
		http:     &http.Client{Timeout: timeout},
		maxItems: maxItems,
	}
}

type searchResponse struct {
	Docs []struct {
		Key              string   `json:"key"`
		Title            string   `json:"title"`
		Subtitle         string   `json:"subtitle"`
		AuthorName       []string `json:"author_name"`
		Publisher        []string `json:"publisher"`
		FirstPublishYear int      `json:"first_publish_year"`
		Language         []string `json:"language"`
		ISBN             []string `json:"isbn"`
		CoverID          int      `json:"cover_i"`
	} `json:"docs"`
}

// Lookup searches Open Library and converts top results into books_index rows.
func (c *Client) Lookup(ctx context.Context, query string, languageHint string) ([]catalog.Book, error) {
	endpoint, err := url.Parse(c.endpoint)
	if err != nil {
		return nil, fmt.Errorf("openlibrarysearch: bad endpoint %q: %w", c.endpoint, err)
	}
	params := endpoint.Query()
	params.Set("q", query)
	params.Set("limit", strconv.Itoa(c.maxItems))
	params.Set("fields", "key,title,subtitle,author_name,publisher,first_publish_year,language,isbn,cover_i")
	endpoint.RawQuery = params.Encode()

	req, err := http.NewRequestWithContext(ctx, http.MethodGet, endpoint.String(), nil)
	if err != nil {
		return nil, fmt.Errorf("openlibrarysearch: building request: %w", err)
	}
	req.Header.Set("User-Agent", "Rafca/1.0 (https://github.com/kutluhangil/Rafca)")

	resp, err := c.http.Do(req)
	if err != nil {
		return nil, fmt.Errorf("openlibrarysearch: querying %q: %w", query, err)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if err != nil {
		return nil, fmt.Errorf("openlibrarysearch: reading response for %q: %w", query, err)
	}
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("openlibrarysearch: %q returned %d", query, resp.StatusCode)
	}

	var decoded searchResponse
	if err := json.Unmarshal(body, &decoded); err != nil {
		return nil, fmt.Errorf("openlibrarysearch: decoding response for %q: %w", query, err)
	}

	books := make([]catalog.Book, 0, len(decoded.Docs))
	for _, doc := range decoded.Docs {
		title := strings.TrimSpace(doc.Title)
		if title == "" {
			continue
		}
		var publisher string
		if len(doc.Publisher) > 0 {
			publisher = strings.TrimSpace(doc.Publisher[0])
		}
		lang := pickLanguage(doc.Language, languageHint)
		isbn13 := pickISBN13(doc.ISBN)
		var coverURL string
		if doc.CoverID > 0 {
			coverURL = fmt.Sprintf("https://covers.openlibrary.org/b/id/%d-M.jpg", doc.CoverID)
		}

		books = append(books, catalog.Book{
			OLKey:       strings.TrimSpace(doc.Key),
			ISBN13:      isbn13,
			Title:       title,
			Subtitle:    strings.TrimSpace(doc.Subtitle),
			Authors:     doc.AuthorName,
			Publisher:   publisher,
			PublishYear: doc.FirstPublishYear,
			Language:    lang,
			CoverURL:    coverURL,
		})
	}
	return books, nil
}

func pickLanguage(langs []string, hint string) string {
	if hint != "" {
		for _, lang := range langs {
			if lang == hint {
				return lang
			}
		}
	}
	if len(langs) > 0 {
		return langs[0]
	}
	return hint
}

func pickISBN13(isbns []string) string {
	for _, raw := range isbns {
		clean := strings.ReplaceAll(strings.TrimSpace(raw), "-", "")
		if len(clean) == 13 && (strings.HasPrefix(clean, "978") || strings.HasPrefix(clean, "979")) {
			return clean
		}
	}
	return ""
}
