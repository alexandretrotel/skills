package main

import (
	"crypto/rsa"
	"crypto/rand"
	"crypto/tls"
	"net/http"
	"os"

	"github.com/golang-jwt/jwt/v5"
)

func main() {
	key, _ := rsa.GenerateKey(rand.Reader, 2048)
	tok := jwt.NewWithClaims(jwt.SigningMethodRS256, jwt.MapClaims{"sub": "svc"})
	_, _ = tok.SignedString(key)
	srv := &http.Server{
		Addr: ":8443",
		TLSConfig: &tls.Config{
			MinVersion:       tls.VersionTLS12,
			CurvePreferences: []tls.CurveID{tls.X25519, tls.CurveP256},
		},
	}
	_ = os.Getenv("DATABASE_URL")
	_ = srv.ListenAndServeTLS("cert.pem", "key.pem")
}
