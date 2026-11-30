# DOGWOOD-SHARP-PUB-FINAL-01-R4 — Final findings register

Date: 2026-11-30

## 1. Corrected finding

| ID | Finding | Final status |
|---|---|---|
| `FINAL-R3-F01` | Production operation 1 stopped before transport because reconciliation did not return a package row. | Corrected and independently verified |

The concrete root cause was an empty optional `-JournalPath` argv element on
PowerShell Core/Linux `Start-Process`, which caused argument loss and reuse of
`-AuthorizationId`.

## 2. New findings

| ID | Finding | Status |
|---|---|---|
| `FINAL-R4-F01` | Diagnostic harness required separate Linux argv forwarding before clean verification. | Closed; diagnostic-only, no production semantics changed |
| `FINAL-R4-F02` | The accepted qualification plan and failed-production live plan are distinct artifacts. | Closed; explicitly distinguished and both verified |

No production defect remains open.

## 3. Preserved findings and constraints

No closed finding or residual qualification was reopened:

- `R1-F03-01` remains closed with preserved historical evidence;
- `R2-F01` remains closed;
- R2 disposition `C` is preserved historically;
- FINAL-01 disposition `C` is preserved historically;
- R3 disposition `C` is preserved historically;
- all four residual qualifications remain preserved;
- no owner authorization is created or implied by this correction.

## 4. Remaining publication gates

The implementation is ready, but publication is not authorized by this commission:

1. Owner must review this R4 correction and independent verification.
2. Owner must issue a separate controlled publication authorization.
3. A production publication attempt must be dispatched only after that decision.
4. Post-publication verification and release finalization remain with the owner.

No automatic production retry has been commissioned.