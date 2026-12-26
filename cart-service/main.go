package main
import (
    "context"
    "log"
    "net/http"
    "os"
    "time"
    "github.com/redis/go-redis/v9"
)
func getEnv(key, fallback string) string {
    if v := os.Getenv(key); v != "" {
        return v
    }
    return fallback
}
func main() {
    port := getEnv("PORT", "8081")
    redisAddr := getEnv("REDIS_ADDR", "localhost:6379")
    productURL := getEnv("PRODUCT_SERVICE_URL", "http://localhost:8000")
    rdb := redis.NewClient(&redis.Options{Addr: redisAddr})
    // Pastikan Redis bisa dihubungi sebelum menerima request
    ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
    defer cancel()
    if err := rdb.Ping(ctx).Err(); err != nil {
        log.Fatalf("Redis tidak bisa dihubungi di %s: %v", redisAddr, err)
    }
    log.Println("Terhubung ke Redis", redisAddr)
    h := &Handler{
        store:    &CartStore{rdb: rdb},
        products: NewProductClient(productURL),
    }
    // Sejak Go 1.22, ServeMux bawaan sudah mendukung method dan path parameter.
    // Jadi kita tidak butuh framework router tambahan.
    mux := http.NewServeMux()
    mux.HandleFunc("GET /health", func(w http.ResponseWriter, r *http.Request) {
        writeJSON(w, http.StatusOK, map[string]string{"status": "ok", "service": "cart-service"})
    })
    mux.HandleFunc("GET /carts/{userId}", h.GetCart)
    mux.HandleFunc("DELETE /carts/{userId}", h.ClearCart)
    mux.HandleFunc("POST /carts/{userId}/items", h.AddItem)
    mux.HandleFunc("PATCH /carts/{userId}/items/{productId}", h.UpdateItem)
    mux.HandleFunc("DELETE /carts/{userId}/items/{productId}", h.RemoveItem)
    log.Printf("cart-service jalan di port %s", port)
    log.Fatal(http.ListenAndServe(":"+port, logRequests(mux)))
}
// Middleware kecil untuk mencatat setiap request di log
func logRequests(next http.Handler) http.Handler {
    return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
        start := time.Now()
        next.ServeHTTP(w, r)
        log.Printf("%s %s (%s)", r.Method, r.URL.Path, time.Since(start).Round(time.Millisecond))
    })
}