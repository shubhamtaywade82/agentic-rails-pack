# RSpec Core consumer-dependent spec audit — v2.74.0

## Scope

This audit covers the 14 RSpec Core/Ruby-only spec blocks that remain after the prepared five-example runtime batch and the 15 non-spec Core fragments. The source is taken from the 161 Ruby fences in the current `RSPEC.md`.

## Result

All 14 examples are syntactically valid and source-reviewed. None should be made to pass by inventing a replacement production class, collaborator, interface, transport response, or security policy. The examples are behavior contracts for consuming application or gem code. The exact required public interfaces are recorded in `consumer-core-spec-readiness-v2.74.0.json`.

| Fence | Subject | Consumer boundary | Main dependency |
|---:|---|---|---|
| 1 | `PriceCalculator` | Domain object | keyword constructor and `#total` |
| 2 | `Account` | Domain object | balance, withdrawal and `InsufficientFunds` |
| 11 | `ReceiptSender` | Application service | injected `ReceiptMailer#deliver` interface |
| 44 | `MyGem::Parser` | Built gem | public `require`, parser and parse error |
| 46 | `MyGem::MemoryAdapter` | Storage adapter | write/read and optional close lifecycle |
| 49 | `JsonDocumentAdapter` | Document adapter | JSON parse contract and shared parse error |
| 72 | `ErrorSubscriber` | Observability boundary | reporter keyword contract and forwarding policy |
| 74 | `Price` | Value object | decimal precision and half-up rounding |
| 89 | `Api::Authentication` | Security boundary | authorization parsing and stable result contract |
| 138 | `Payments::GatewayConfiguration` | Configuration | synthetic endpoint/key and configuration error |
| 139 | `Payments::CredentialResolver` | Secret resolution | ENV precedence and restoration |
| 140 | `Payments::GatewayClient` | External provider boundary | host-owned failing transport and redaction contract |
| 159 | `CheckoutFlow` | Feature flag boundary | actor-aware flag reader and selected mode |
| 160 | `FastSlugNormalizer` | Utility/library | consumer-loaded normalizer and normalization policy |

## Additional corrections made to the handbook

1. **Fence 46:** made the optional `close` method's cleanup semantics explicit. In Ruby, an exception raised by `close` from an `ensure` clause can replace the original write/read/assertion exception. A potentially-raising cleanup contract needs a non-raising test close or an exception-preserving cleanup helper.
2. **Fence 49:** stated that the shared example expects `JsonDocumentAdapter` to honor the common `DocumentAdapter::ParseError` contract. If implementations have different public error types, parameterize the error class rather than creating an artificial common namespace.
3. **Fence 160:** stated that `FastSlugNormalizer` must be loaded through the gem's real entry point or the consuming application's spec bootstrap; the shared example does not provide an implementation.

Fence 140 already documents the `failing_transport` as host-owned and warns against inventing its method/response contract. The other subjects are similarly consumer-dependent as detailed in the JSON manifest.

## Runtime status

- RSpec fences: 161/161 `ruby -c` passed under Ruby 3.3.8.
- The 14 selected source fences each pass `ruby -c`.
- Current handbook examples executed by RSpec: **0/161**.
- The prepared standalone Core runner verifies its six pinned gems and stops at `bundle check`; the six exact gems are missing. An explicit `gem install rspec -v 3.13.2` retry failed because `rubygems.org` could not resolve.
- Do not treat source/API review, syntax checking, or separate Minitest probes as RSpec runtime evidence.

## Recommended execution order

1. Run the standalone five-example Core batch (fences 77, 83, 156 and 157) after the pinned bundle is installed.
2. Run pure application domain/value-object specs (1, 2, 74) against the actual consumer code.
3. Run service/security/configuration specs (11, 72, 89, 138, 139, 140, 159) in the consuming application bundle.
4. Run gem and adapter contract specs (44, 46, 49, 160) against built artifacts or the real source package and isolated consumer bundle.
5. Record example/failure/pending counts, dependency versions, seed, and command for each lane.

No consumer implementation was invented and no GitHub changes were pushed.
