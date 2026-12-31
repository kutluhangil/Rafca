package httpapi

import (
	"bytes"
	"encoding/json"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/kutluhangil/rafca/services/match/internal/matcher"
)

func testAPI() *API {
	logger := slog.New(slog.NewTextHandler(io.Discard, nil))
	return New(nil, nil, nil, "test", logger)
}

func TestHandleMatchRejectsOversizedBatch(t *testing.T) {
	api := testAPI()
	handler := api.Handler(NewRateLimiter(10, time.Minute))

	spines := make([]matcher.Spine, maxSpinesPerBatch+1)
	for i := range spines {
		spines[i] = matcher.Spine{ID: "c", Forward: "Dune"}
	}
	payload, _ := json.Marshal(matchRequest{Spines: spines})

	req := httptest.NewRequest(http.MethodPost, "/v1/match", bytes.NewReader(payload))
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)

	if rec.Code != http.StatusBadRequest {
		t.Fatalf("status = %d, want 400 (body: %s)", rec.Code, rec.Body.String())
	}
}

func TestHandleMatchRejectsBodyOverLimitWith413(t *testing.T) {
	api := testAPI()
	handler := api.Handler(NewRateLimiter(10, time.Minute))

	oversized := `{"spines":[{"id":"1","forward":"` + strings.Repeat("a", maxRequestBytes+64) + `"}]}`
	req := httptest.NewRequest(http.MethodPost, "/v1/match", strings.NewReader(oversized))
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)

	if rec.Code != http.StatusRequestEntityTooLarge {
		t.Fatalf("status = %d, want 413 (body: %s)", rec.Code, rec.Body.String())
	}
}

func TestHandleEnhanceDoesNotLeakEnvNamesWhenUnconfigured(t *testing.T) {
	api := testAPI()
	handler := api.Handler(NewRateLimiter(10, time.Minute))

	req := httptest.NewRequest(http.MethodPost, "/v1/enhance", strings.NewReader(`{"image":"AA==","media_type":"image/png"}`))
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)

	if rec.Code != http.StatusServiceUnavailable {
		t.Fatalf("status = %d, want 503", rec.Code)
	}
	if strings.Contains(rec.Body.String(), "VLM_API_KEY") {
		t.Fatalf("response leaked internal env name: %s", rec.Body.String())
	}
}

func TestHandleMatchRejectsOversizedSpineText(t *testing.T) {
	api := testAPI()
	handler := api.Handler(NewRateLimiter(10, time.Minute))

	longText := strings.Repeat("İ", maxSpineTextRunes+1)
	payload, _ := json.Marshal(matchRequest{
		Spines: []matcher.Spine{{ID: "c1", Forward: longText}},
	})
	req := httptest.NewRequest(http.MethodPost, "/v1/match", bytes.NewReader(payload))
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)

	if rec.Code != http.StatusBadRequest {
		t.Fatalf("status = %d, want 400 (body: %s)", rec.Code, rec.Body.String())
	}
}

func TestHealthEndpointIsExemptFromRateLimit(t *testing.T) {
	api := testAPI()
	limiter := NewRateLimiter(1, time.Minute)
	handler := api.Handler(limiter)

	// Exhaust IP quota on /v1/match
	for i := 0; i < 2; i++ {
		req := httptest.NewRequest(http.MethodPost, "/v1/match", strings.NewReader(`{"spines":[]}`))
		req.RemoteAddr = "127.0.0.1:1234"
		rec := httptest.NewRecorder()
		handler.ServeHTTP(rec, req)
	}

	// Verify /v1/match is now rate-limited with 429
	blocked := httptest.NewRequest(http.MethodPost, "/v1/match", strings.NewReader(`{"spines":[]}`))
	blocked.RemoteAddr = "127.0.0.1:1234"
	blockedRec := httptest.NewRecorder()
	handler.ServeHTTP(blockedRec, blocked)
	if blockedRec.Code != http.StatusTooManyRequests {
		t.Fatalf("expected 429 on /v1/match after limit exhausted, got %d", blockedRec.Code)
	}

	// /v1/health should bypass the rate limiter and answer 503 (nil store) rather than 429 or panic.
	healthReq := httptest.NewRequest(http.MethodGet, "/v1/health", nil)
	healthReq.RemoteAddr = "127.0.0.1:1234"
	healthRec := httptest.NewRecorder()
	handler.ServeHTTP(healthRec, healthReq)
	if healthRec.Code != http.StatusServiceUnavailable {
		t.Fatalf("/v1/health status = %d, want 503", healthRec.Code)
	}
}
