package main

import (
	"embed"
	"io/fs"
	"log"
	"net/http"
	"os"
	"path"
	"strings"
)

//go:embed static
var staticFS embed.FS

// canonicalHosts maps www hosts to the apex domain they 301 to.
var canonicalHosts = map[string]string{
	"www.lunargen.com": "lunargen.com",
	"www.lunargen.dev": "lunargen.dev",
}

func main() {
	sub, err := fs.Sub(staticFS, "static")
	if err != nil {
		log.Fatal(err)
	}

	fileServer := http.FileServer(http.FS(sub))

	mux := http.NewServeMux()
	mux.Handle("/", withSEO(fileServer))

	// LUNARGEN_ADDR overrides where it listens (the NixOS module sets it).
	addr := "localhost:9393"
	if a := os.Getenv("LUNARGEN_ADDR"); a != "" {
		addr = a
	}
	log.Printf("Lunargen serving on http://%s", addr)
	if err := http.ListenAndServe(addr, mux); err != nil {
		log.Fatal(err)
	}
}

// withSEO redirects www hosts to the apex domain and sets cache headers.
func withSEO(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		host := strings.ToLower(r.Host)
		if apex, ok := canonicalHosts[host]; ok {
			http.Redirect(w, r, "https://"+apex+r.URL.RequestURI(), http.StatusMovedPermanently)
			return
		}

		switch path.Ext(r.URL.Path) {
		case ".png", ".svg", ".ico", ".css":
			w.Header().Set("Cache-Control", "public, max-age=86400")
		default:
			w.Header().Set("Cache-Control", "public, max-age=300")
		}

		next.ServeHTTP(w, r)
	})
}
