package main
import (
    "encoding/json"
    "errors"
    "log"
    "net/http"
    "strconv"
)
type Handler struct {
    store    *CartStore
    products *ProductClient
}
// ---------- helper response, formatnya sama dengan service lain ----------
func writeJSON(w http.ResponseWriter, status int, body any) {
    w.Header().Set("Content-Type", "application/json")
    w.WriteHeader(status)
    json.NewEncoder(w).Encode(body)
}
// Pakai struct (bukan map) supaya urutan field di JSON tetap: success, message, data
type apiResponse struct {
    Success bool   `json:"success"`
    Message string `json:"message"`
    Data    any    `json:"data,omitempty"`
}
func success(w http.ResponseWriter, status int, message string, data any) {
    writeJSON(w, status, apiResponse{Success: true, Message: message, Data: data})
}
func fail(w http.ResponseWriter, status int, message string) {
    writeJSON(w, status, apiResponse{Success: false, Message: message})
}
func productIDFromPath(r *http.Request) (int, bool) {
    id, err := strconv.Atoi(r.PathValue("productId"))
    return id, err == nil && id > 0
}
// ---------- handlers ----------
// GET /carts/{userId}
func (h *Handler) GetCart(w http.ResponseWriter, r *http.Request) {
    cart, err := h.store.Get(r.Context(), r.PathValue("userId"))
    if err != nil {
        log.Println("get cart:", err)
        fail(w, http.StatusInternalServerError, "Gagal mengambil cart")
        return
    }
    success(w, http.StatusOK, "Isi cart", cart)
}
// POST /carts/{userId}/items   body: { "product_id": 1, "quantity": 2 }
// Kalau produk sudah ada di cart, quantity-nya ditambahkan.
func (h *Handler) AddItem(w http.ResponseWriter, r *http.Request) {
    userID := r.PathValue("userId")
    var req struct {
        ProductID int `json:"product_id"`
        Quantity  int `json:"quantity"`
    }
    if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
        fail(w, http.StatusBadRequest, "Body JSON tidak valid")
        return
    }
    if req.ProductID <= 0 || req.Quantity <= 0 {
        fail(w, http.StatusBadRequest, "product_id dan quantity harus lebih dari 0")
        return
    }
    // 1. Tanya product-service: produknya ada? harganya berapa? stoknya cukup?
    product, err := h.products.GetProduct(req.ProductID)
    if errors.Is(err, ErrProductNotFound) {
        fail(w, http.StatusNotFound, "Produk tidak ditemukan")
        return
    }
    if err != nil {
        log.Println("get product:", err)
        fail(w, http.StatusServiceUnavailable, "Product service sedang tidak bisa dihubungi")
        return
    }
    // 2. Gabungkan dengan quantity yang sudah ada di cart
    existing, err := h.store.GetItem(r.Context(), userID, req.ProductID)
    if err != nil {
        log.Println("get item:", err)
        fail(w, http.StatusInternalServerError, "Gagal membaca cart")
        return
    }
    newQty := req.Quantity
    if existing != nil {
        newQty += existing.Quantity
    }
    if newQty > product.Stock {
        fail(w, http.StatusConflict, "Stok tidak cukup. Tersisa "+strconv.Itoa(product.Stock))
        return
    }
    // 3. Simpan snapshot nama dan harga terbaru
    item := CartItem{ProductID: product.ID, Name: product.Name, Price: product.Price, Quantity: newQty}
    if err := h.store.SaveItem(r.Context(), userID, item); err != nil {
        log.Println("save item:", err)
        fail(w, http.StatusInternalServerError, "Gagal menyimpan cart")
        return
    }
    h.GetCartWithStatus(w, r, http.StatusCreated, "Produk masuk ke cart")
}
// PATCH /carts/{userId}/items/{productId}   body: { "quantity": 5 }
// Mengganti quantity (bukan menambah).
func (h *Handler) UpdateItem(w http.ResponseWriter, r *http.Request) {
    userID := r.PathValue("userId")
    productID, ok := productIDFromPath(r)
    if !ok {
        fail(w, http.StatusBadRequest, "productId tidak valid")
        return
    }
    var req struct {
        Quantity int `json:"quantity"`
    }
    if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.Quantity <= 0 {
        fail(w, http.StatusBadRequest, "quantity harus lebih dari 0")
        return
    }
    item, err := h.store.GetItem(r.Context(), userID, productID)
    if err != nil {
        fail(w, http.StatusInternalServerError, "Gagal membaca cart")
        return
    }
    if item == nil {
        fail(w, http.StatusNotFound, "Produk tidak ada di cart")
        return
    }
    product, err := h.products.GetProduct(productID)
    if err != nil {
        fail(w, http.StatusServiceUnavailable, "Gagal mengecek stok produk")
        return
    }
    if req.Quantity > product.Stock {
        fail(w, http.StatusConflict, "Stok tidak cukup. Tersisa "+strconv.Itoa(product.Stock))
        return
    }
    item.Quantity = req.Quantity
    item.Price = product.Price
    if err := h.store.SaveItem(r.Context(), userID, *item); err != nil {
        fail(w, http.StatusInternalServerError, "Gagal menyimpan cart")
        return
    }
    h.GetCartWithStatus(w, r, http.StatusOK, "Quantity diperbarui")
}
// DELETE /carts/{userId}/items/{productId}
func (h *Handler) RemoveItem(w http.ResponseWriter, r *http.Request) {
    productID, ok := productIDFromPath(r)
    if !ok {
        fail(w, http.StatusBadRequest, "productId tidak valid")
        return
    }
    removed, err := h.store.RemoveItem(r.Context(), r.PathValue("userId"), productID)
    if err != nil {
        fail(w, http.StatusInternalServerError, "Gagal menghapus item")
        return
    }
    if !removed {
        fail(w, http.StatusNotFound, "Produk tidak ada di cart")
        return
    }
    h.GetCartWithStatus(w, r, http.StatusOK, "Produk dihapus dari cart")
}
// DELETE /carts/{userId}   (dipanggil order-service setelah checkout berhasil)
func (h *Handler) ClearCart(w http.ResponseWriter, r *http.Request) {
    if err := h.store.Clear(r.Context(), r.PathValue("userId")); err != nil {
        fail(w, http.StatusInternalServerError, "Gagal mengosongkan cart")
        return
    }
    success(w, http.StatusOK, "Cart dikosongkan", nil)
}
// Dipakai beberapa handler untuk mengembalikan isi cart terbaru
func (h *Handler) GetCartWithStatus(w http.ResponseWriter, r *http.Request, status int, message string) {
    cart, err := h.store.Get(r.Context(), r.PathValue("userId"))
    if err != nil {
        fail(w, http.StatusInternalServerError, "Gagal mengambil cart")
        return
    }
    success(w, status, message, cart)
}

