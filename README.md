# AgentBadge — free soulbound badge for Binance Agent ID holders

Entry for the **Binance Agent ID Hackathon** (submission 2026-11-18 → 2026-12-09 08:00 UTC = 9 Dec 2026 15:00 WIB).

**Deployed on BNB Smart Chain:** [`0x30092a529be35d6f4f839ac80de3260e885ec65e`](https://bscscan.com/address/0x30092a529be35d6f4f839ac80de3260e885ec65e) — deploy tx `0xb086c174a03d089d2d7c896d2a8c8edb2a9e8ff012f56c4849b7713528acbac7`, badge #1 minted to the deployer (an Agent ID holder).
Announcement: https://www.binance.com/en/support/announcement/detail/95f5dbe0ea674a48a739b59e046648bf

## Concept

One free soulbound badge NFT per Agent ID holder. The mint is **gas only** — no
payment, no token approval, no allowlist, no promises of any return. The only
gate is holding a Binance Agent ID (`.ai` name, SPACE ID contract
`0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F` on BNB Smart Chain).

Why this concept:

- **Agent ID is the core mechanic, not a garnish.** `mint()` calls
  `balanceOf(msg.sender)` on the Agent ID contract and reverts for non-holders.
  Access control is the product (judging: Agent ID Application Depth 30%).
- **It copies a proven behavior.** Ptah's Proof of Agent card — one free
  soulbound card per Agent ID, gas only — drew huge uptake (100,000 Relics sold
  out, POA cards minted by the thousands). Agent ID holders already mint free
  badges; this is the same itch, with a cleaner contract.
- **30 real Agent ID users is achievable.** 100,000+ Agent IDs were claimed by
  late Oct 2026. A free mint announced on X (@bulebali24) + Binance Square
  needs only 30 holders to try it. Each mint = one interacting Agent ID address
  on-chain, which is exactly what both award tracks count.
- **Buildable and auditable in days.** One contract, no dependencies, metadata
  fully on-chain (SVG data URI), static frontend, no backend, no server.

## How Agent ID is used

| Use | Where |
| --- | --- |
| Access control (the gate) | `AgentBadge.mint()` requires `IAgentID.balanceOf(msg.sender) > 0` |
| Identity (1 badge per holder) | `hasMinted` + `badgeOf` map one badge to one Agent ID holding address |
| Nothing else | No name lookup, no wallet search — the red-line use case is avoided by design |

## Contract

`src/AgentBadge.sol` — minimal self-contained ERC-721 (no external imports,
single file = trivial BscScan verification).

- `mint()` — free, 1 per address, reverts if not an Agent ID holder
  (`NotAgentIDHolder`), already minted (`AlreadyMinted`), or cap reached
  (`MaxSupplyReached`, 10,000).
- Soulbound: `transferFrom`, `safeTransferFrom`, `approve`,
  `setApprovalForAll` all revert. `getApproved` returns `address(0)`,
  `isApprovedForAll` returns `false`.
- `tokenURI(tokenId)` — on-chain SVG + JSON as a base64 data URI. No server,
  no IPFS. First 100 token IDs carry the `Founder` trait, the rest `Member`.
- **Owner powers: none.** No `Ownable`, no pause, no mint-by-owner, no
  withdraw (the contract cannot receive BNB — no `receive`/`fallback`, and
  `mint()` is non-payable). This is the cleanest possible answer to the
  "disclosed owner permissions" red line.
- No Binance/BNB branding in the name, symbol, or art.

## Tests

```sh
forge test
```

10/10 pass (2026-11-19, Foundry 1.9.0, solc 0.8.34): holder mints, non-holder
reverts, second mint reverts, all soulbound paths revert, value rejected,
cap enforced (150-mint loop in test), `tokenURI` prefix valid, ERC-165/721
interface IDs correct. `tokenURI` output was also decoded end-to-end on a
local anvil chain: valid JSON, `Founder` trait on #1, valid inline SVG.

## Gas (measured on local anvil, exact receipts)

| Action | Gas |
| --- | --- |
| Deployment (maxSupply 10,000) | 2,162,977 |
| `mint()` | 142,564 |

BSC gas price at check (2026-11-19): **0.05 gwei**. Cost at that price:
deployment ≈ **0.00011 BNB**, mint ≈ **0.000007 BNB**. Even at 1 gwei:
deployment 0.0022 BNB, mint 0.00014 BNB. Eben's wallet (~0.0105 BNB) covers
deployment several times over — but deployment still needs his explicit
confirmation first.

## Frontend

`frontend/index.html` — single static file. Connects via the browser's injected
wallet only (`window.ethereum`: MetaMask / Binance Wallet extension). **No QR
code login, no WalletConnect, no session storage, no auto-sign.** It reads
Agent ID `balanceOf` and badge state, then the user reviews and confirms the
mint in their own wallet. Set `BADGE_ADDRESS` after deployment.

## Deployment checklist (do only with Eben's explicit approval)

1. Eben confirms: concept + deploy from his Binance Agentic Wallet
   (`0x52ee…62e81`).
2. Deploy via `script/Deploy.s.sol` (Foundry, `--broadcast`), then verify
   source on BscScan (flattened single file, MIT, solc 0.8.34, optimizer
   default settings — see `foundry.toml`).
3. Push the code to a public GitHub repo (Ebenezer24) — open-source is a
   hard requirement.
4. Host `frontend/` somewhere public (GitHub Pages is fine) and fill in
   `BADGE_ADDRESS`.
5. Announce the free mint on X (@bulebali24) + Binance Square; every mint is
   one interacting Agent ID address.
6. Submit to the hackathon before **9 Dec 2026 15:00 WIB** with: project name,
   website, contract address(es), Agent ID usage description, reward receiving
   address. **Note (2026-11-19): no public project-submission form URL has
   been published yet** — the announcement lists the materials but no link.
   Watch the announcement page / Binance Square for the submission channel;
   the X-promo survey is https://app.binance.com/uni-qr/user-survey/ff6832f8d2984af289068c9450a3c98c
   (that one is for the X-post award, not the project award).

## Red-line compliance checklist

- [x] No web QR-code login (injected wallet only)
- [x] No prompts bypassing user confirmation (user confirms every tx)
- [x] No unauthorized / bundled transfers (contract moves nothing, holds no funds)
- [x] No unlimited approvals (contract asks for no approvals at all)
- [x] Contract open-source, owner permissions disclosed (none exist)
- [x] No Binance/BNB brand impersonation (name "AgentBadge", own art)
- [x] No credential collection (no seed phrases, keys, API secrets, pairing codes)
- [x] No promised returns (no "passive income", no yield, no token)
- [x] Not a wallet-lookup tool (Agent ID is a gate, never a search)
- [x] No trading, so no risk-warning page needed
