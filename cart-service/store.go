package main

import (
	"context"
	"encoding/json"
	"errors"
	"sort"
	"strconv"

	"github.com/redis/go-redis/v9"
)

type CartItem struct {
	ProductID int     `json:"product_id"`
	Name      string  `json:"name"`
	Price     float64 `json:"price"`
	Quantity  int     `json:"quantity"`
	Subtotal  float64 `json:"subtotal"` // dihitung di Get
}

type Cart struct {
	UserID string     `json:"user_id"`
	Items  []CartItem `json:"items"`
	Total  float64    `json:"total"`
}

// CartStore menyimpan cart di Redis sebagai hash:
// key "cart:{userId}", field = product_id, value = JSON CartItem
type CartStore struct {
	rdb *redis.Client
}

func cartKey(userID string) string {
	return "cart:" + userID
}

// Get mengambil seluruh isi cart. Cart yang belum ada dianggap kosong.
func (s *CartStore) Get(ctx context.Context, userID string) (*Cart, error) {
	values, err := s.rdb.HGetAll(ctx, cartKey(userID)).Result()
	if err != nil {
		return nil, err
	}
	cart := &Cart{UserID: userID, Items: []CartItem{}}
	for _, value := range values {
		var item CartItem
		if err := json.Unmarshal([]byte(value), &item); err != nil {
			return nil, err
		}
		item.Subtotal = item.Price * float64(item.Quantity)
		cart.Items = append(cart.Items, item)
		cart.Total += item.Subtotal
	}
	// Urutan hash di Redis tidak tetap, jadi diurutkan di sini
	sort.Slice(cart.Items, func(i, j int) bool {
		return cart.Items[i].ProductID < cart.Items[j].ProductID
	})
	return cart, nil
}

// GetItem mengembalikan nil kalau produk tidak ada di cart.
func (s *CartStore) GetItem(ctx context.Context, userID string, productID int) (*CartItem, error) {
	value, err := s.rdb.HGet(ctx, cartKey(userID), strconv.Itoa(productID)).Result()
	if errors.Is(err, redis.Nil) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	var item CartItem
	if err := json.Unmarshal([]byte(value), &item); err != nil {
		return nil, err
	}
	return &item, nil
}

// SaveItem menambah item baru atau menimpa item yang sudah ada.
func (s *CartStore) SaveItem(ctx context.Context, userID string, item CartItem) error {
	data, err := json.Marshal(item)
	if err != nil {
		return err
	}
	return s.rdb.HSet(ctx, cartKey(userID), strconv.Itoa(item.ProductID), data).Err()
}

// RemoveItem mengembalikan false kalau produk memang tidak ada di cart.
func (s *CartStore) RemoveItem(ctx context.Context, userID string, productID int) (bool, error) {
	deleted, err := s.rdb.HDel(ctx, cartKey(userID), strconv.Itoa(productID)).Result()
	return deleted > 0, err
}

// Clear mengosongkan cart.
func (s *CartStore) Clear(ctx context.Context, userID string) error {
	return s.rdb.Del(ctx, cartKey(userID)).Err()
}
