BINARY := lunargen

.PHONY: build install run clean

build:
	CGO_ENABLED=0 go build -o $(BINARY) .

install: build
	sudo install -m 0755 $(BINARY) /usr/local/bin/$(BINARY)
	sudo install -m 0644 lunargen.service /etc/systemd/system/lunargen.service
	sudo systemctl daemon-reload
	sudo systemctl enable --now lunargen

run: build
	./$(BINARY)

clean:
	rm -f $(BINARY)
