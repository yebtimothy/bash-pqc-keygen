.PHONY: all build test clean

all: build chmod-scripts

build:
	go build -o pqc-tool ./cmd/pqc-tool

chmod-scripts:
	chmod +x pqc-keygen.sh pqc-sign.sh pqc-ca.sh

test: build chmod-scripts
	@echo "=================================================="
	@echo "Running Post-Quantum Cryptography Suite Tests..."
	@echo "=================================================="
	@echo ""
	
	@echo "[TEST 1] Initializing Root CA..."
	./pqc-ca.sh init-ca --out ca --subject "PQC Root CA"
	@if [ ! -f ca.key ] || [ ! -f ca.pub ] || [ ! -f ca.crt ]; then \
		echo "TEST 1 FAILED: CA files missing"; exit 1; \
	fi
	@echo "TEST 1 PASSED"
	@echo ""

	@echo "[TEST 2] Generating Server ML-KEM-768 Keypair..."
	./pqc-keygen.sh --type mlkem768 --out server
	@if [ ! -f server.key ] || [ ! -f server.pub ]; then \
		echo "TEST 2 FAILED: Server keys missing"; exit 1; \
	fi
	@echo "TEST 2 PASSED"
	@echo ""

	@echo "[TEST 3] Generating Client ML-DSA-65 Keypair..."
	./pqc-keygen.sh --type mldsa65 --out client
	@if [ ! -f client.key ] || [ ! -f client.pub ]; then \
		echo "TEST 3 FAILED: Client keys missing"; exit 1; \
	fi
	@echo "TEST 3 PASSED"
	@echo ""

	@echo "[TEST 4] Signing Server Public Key with CA..."
	./pqc-ca.sh sign --pub server.pub --ca-cert ca.crt --ca-key ca.key --out server.crt --subject "PQC Server Node"
	@if [ ! -f server.crt ]; then \
		echo "TEST 4 FAILED: Server certificate not generated"; exit 1; \
	fi
	@echo "TEST 4 PASSED"
	@echo ""

	@echo "[TEST 5] Verifying Server Certificate..."
	./pqc-ca.sh verify --cert server.crt --ca-cert ca.crt
	@echo "TEST 5 PASSED"
	@echo ""

	@echo "[TEST 6] Signing File (Makefile) using Client Private Key..."
	./pqc-sign.sh sign --key client.key --file Makefile --out test.sig
	@if [ ! -f test.sig ]; then \
		echo "TEST 6 FAILED: Signature file missing"; exit 1; \
	fi
	@echo "TEST 6 PASSED"
	@echo ""

	@echo "[TEST 7] Verifying Signature of File..."
	./pqc-sign.sh verify --key client.pub --file Makefile --sig test.sig
	@echo "TEST 7 PASSED"
	@echo ""

	@echo "=================================================="
	@echo "All post-quantum cryptography tests PASSED!"
	@echo "=================================================="
	@echo ""
	@$(MAKE) clean-temp

clean-temp:
	rm -f ca.key ca.pub ca.crt
	rm -f server.key server.pub server.crt
	rm -f client.key client.pub
	rm -f test.sig

clean: clean-temp
	rm -f pqc-tool
