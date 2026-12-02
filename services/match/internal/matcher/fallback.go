package matcher

import (
	"context"

	"github.com/kutluhangil/rafca/services/match/internal/catalog"
)

// ChainFallback queries fallback providers in order and returns the first
// non-empty result set, continuing past upstream rate-limit or network errors.
type ChainFallback struct {
	providers []Fallback
}

// NewChainFallback builds a sequential fallback chain, skipping nil entries.
func NewChainFallback(providers ...Fallback) *ChainFallback {
	filtered := make([]Fallback, 0, len(providers))
	for _, p := range providers {
		if p != nil {
			filtered = append(filtered, p)
		}
	}
	return &ChainFallback{providers: filtered}
}

// Lookup tries each provider in order until one returns books.
func (c *ChainFallback) Lookup(ctx context.Context, query string, languageHint string) ([]catalog.Book, error) {
	var lastErr error
	for _, provider := range c.providers {
		books, err := provider.Lookup(ctx, query, languageHint)
		if err != nil {
			lastErr = err
			continue
		}
		if len(books) > 0 {
			return books, nil
		}
	}
	return nil, lastErr
}
