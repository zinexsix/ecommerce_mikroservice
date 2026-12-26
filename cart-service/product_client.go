package main
import (
    "encoding/json"
    "errors"
    "fmt"
    "net/http"
    "time"
)
var ErrProductNotFound = errors.New("produk tidak ditemukan")
type Product struct {
    ID    int     `json:"id"`
    Name  string  `json:"name"`
    Price float64 `json:"price"`
    Stock int     `json:"stock"`
}
type ProductClient struct {
    baseURL string
    http    *http.Client
}
func NewProductClient(baseURL string) *ProductClient {
    return &ProductClient{
        baseURL: baseURL,
        // Selalu pasang timeout saat memanggil service lain.
        // Tanpa ini, kalau product-service hang, cart-service ikut hang.
        http: &http.Client{Timeout: 3 * time.Second},
    }
}
// GetProduct memanggil GET {PRODUCT_SERVICE_URL}/api/products/{id}
func (c *ProductClient) GetProduct(id int) (*Product, error) {
    resp, err := c.http.Get(fmt.Sprintf("%s/api/products/%d", c.baseURL, id))
    if err != nil {
        return nil, fmt.Errorf("product-service tidak bisa dihubungi: %w", err)
    }
    defer resp.Body.Close()
    if resp.StatusCode == http.StatusNotFound {
        return nil, ErrProductNotFound
    }
    if resp.StatusCode != http.StatusOK {
        return nil, fmt.Errorf("product-service membalas status %d", resp.StatusCode)
    }
    // Bentuk response product-service: { success, message, data: {...produk} }
    var body struct {
        Data Product `json:"data"`
    }
    if err := json.NewDecoder(resp.Body).Decode(&body); err != nil {
        return nil, fmt.Errorf("response product-service tidak bisa dibaca: %w", err)
    }
    return &body.Data, nil
}