# STATE — Somnul Contează (betterSleep): shopless, advertiser simulator, article covers, rename (2026-12-11, branch `shopless`)

Short by design (upstream FIX-16 shape): where the project is and what comes
next. The dated history — better-base's FIX-* phases and betterSleep's BS-*
phases — is `docs/CHANGELOG.md`; the map is `docs/ARCHITECTURE.md`
(§ "betterSleep surfaces" for the product layer); commands and quirks
`docs/RUNBOOK.md`; tests `docs/TESTING.md`; the migration contract
`docs/MIGRATIONS.md`; the constitution `PROMPT.md`.

## Where we are

- **Docker (2026-12-21, branch `shopless`).** A root `Dockerfile` (targets
  `runtime` and `tools`) and `docker-compose.app.yml` run the whole site in
  containers: Postgres, MinIO, a one-shot init (migrate, bucket, `seed:base`)
  and the app on :8080. The stack never reads service URLs or credentials
  from the root `.env`. `docs/RUNBOOK.md` § "Everything in Docker",
  `DEPLOYMENT.md` § "As a container". `node-version.spec.ts` now covers the
  Dockerfile. Deferred: building the image in CI, a cron sidecar. Open, not
  caused by this: `pnpm audit --prod --audit-level=high` now fails on new
  advisories (among them `better-auth`), so `pnpm gate` is red.
- **Renamed to Somnul Contează, domain `somnulconteaza.ro` (2026-12-11,
  branch `shopless`).** The site config now says `name: 'Somnul Contează'`
  and `domain: 'somnulconteaza.ro'`, and email goes from
  `salut@somnulconteaza.ro`. Everything user-facing follows from those
  values: header, footer, `<title>`, emails, and the ads' `utm_source`.
  The repository and code identifiers keep the internal name `betterSleep`.
  See § "Rename" below for the steps outside the repository.
- **Article cover photos (2026-12-11, branch `shopless`).** Every one of
  the 40 articles now has a cover photo. They are free CC0 stock photos
  (StockSnap and Rawpixel's public-domain set, found through the Openverse
  API), chosen for the topic and treated as one set: cropped to 16:10
  (960×600) and given the same warm, muted grade (brown shadows, cream
  highlights, the site palette) so the blog reads as one visual identity.
  Details are in § "Article cover photos" below.
- **Advertiser simulator (2026-12-10, branch `shopless`).** Article ads now
  come from an **advertiser API**, not from the products table. Each article
  sends its tags and gets 1–2 products from the advertiser's catalogue,
  linking to the product page on zenyth.ro with `utm_*` tracking. The
  advertiser is simulated: a vendored snapshot of the whole zenyth.ro shop
  (164 products, captured 2026-12-10, 159 of them tagged into the site's
  vocabulary), a deterministic matching engine, a public endpoint
  `/api/advertiser/v1/ads`, and an admin page `/admin/advertiser` showing
  every article's request and answer. `ADVERTISER_PROVIDER=http` swaps in a
  real network over the same protocol. Details are in § "Advertiser
  simulator" below and `src/lib/modules/advertiser/README.md`.
- **Shopless (2026-12-10, branch `shopless`, not merged, not pushed).** The
  site no longer sells anything: cart, checkout, Stripe, orders, invoices /
  e-Factura, shipping / courier, `/magazin` and `/cos` are removed. Products
  are now **affiliate products**: an outbound link (`affiliate_url`), a
  `merchant` and `tags`. Articles carry `tags` too, and an article page shows
  labelled ads ("Publicitate · link afiliat", `rel="sponsored"`). Since the
  advertiser simulator, those ads are the advertiser's 1–2 offers: the first
  goes inline before the middle `<h2>`, the second in an end strip with the
  disclosure. The landing night-map chips still link out from the products
  table. Details are in `docs/CHANGELOG.md` § "Shopless" and
  `src/lib/modules/affiliate/README.md`. The bullets
  that follow describe `main` (BS-11 and its hotfixes). Wherever they mention
  the shop, they are history on this branch.
- **One codebase carrying both lines.** BS-11 merged better-base
  `feat/vercel-neon` @ `8d8146e` (FIX-9…FIX-18, 149 commits since the fork
  point `8ad14ac`) into betterSleep (BS-0…BS-10) as one merge commit
  (`cd0b58f`, second parent `8d8146e`), then made it compile, kept both test
  suites, regenerated the two local columns as migration **0028**, removed the
  `life` site again, vendored **formComp 0.4.0** and re-cut the docs. Upstream's
  launch blockers this repo still had are closed here now: the percent-encoded
  admin-guard bypass (FIX-9), partial / pending refunds (FIX-10), fiscal PDFs
  in a private bucket + the e-Factura queue (FIX-12), the mail-queue fixes
  (FIX-13), media quarantine (FIX-15), the ordered `ci.yml` deploy (FIX-16),
  `pnpm gate` with the audit (FIX-18). betterSleep's product layer — landing,
  archetype quiz, `/tipuri`, the 40 articles + 33 products, launch-safety
  guards, SEO, GDPR export — is intact on top.
- Feature-complete for launch; what remains is human work (below).
- Two deployment targets from one build: adapter-node and Vercel + Neon
  (`DEPLOY_TARGET=vercel DB_DRIVER=neon`), both green.
- Single site, single locale: `SITE_ID=sleep`, `messages/ro.json` only.
- **Hotfix 2026-09-09 — Vercel 500s on every media-importing route.**
  `sanitize-html` 2.17.6+ depends on `htmlparser2` ^12, which is ESM-only;
  sanitize-html itself is CommonJS, so loading it needs Node's `require(esm)`.
  Vercel's `nodejs22.x` runtime has none, and every route whose server chunk
  imports the media module (`/blog`, `/magazin`, `/quiz/*`, `/pagini/*`,
  `/tipuri/*`, `/sanatate/*`, `/cos`, `sitemap.xml`, `/api/health/ready`)
  answered 500 `ERR_REQUIRE_ESM` before its `load` ran; `/`, `/asistent` and
  `/api/health` were fine. Local Node 22.12+/24 masks it (reproduce with
  `node --no-experimental-require-module`). Pinned `sanitize-html` to exactly
  **2.17.5** (htmlparser2 ^10, dual CJS/ESM);
  `media/sanitize-html-cjs.spec.ts` fails on any bump that drags in an
  ESM-only htmlparser2 again. Lift the pin only once Vercel's runtime (or a
  sanitize-html release shipping ESM) makes the test pass.
- **Production seeded 2026-09-09** with `pnpm seed:base` against Neon + R2:
  pillar, 4 nurture sequences, the archetype quiz (`/quiz/arhetip-somn` was
  404), the 40 articles and 33 products. Two MinIO-shaped bootstrap steps
  had to be fixed first: `ensureBucket` now treats CreateBucket→AccessDenied
  plus a reachable bucket as `exists` (a bucket-scoped R2 token cannot create
  buckets; `storage-bootstrap.spec.ts`), and `scripts/seed.ts` warns instead
  of dying when `allowPublicRead` is refused (R2 has no bucket policies —
  `NotImplemented`; public read is the custom-domain binding). The vendored
  bundles carry no images, so every article/product cover is `null` until
  media is uploaded in `/admin/media`.
- **Redesign 2026-09-09 — "paper & ink".** The blue header bar and the
  indigo night hero are gone. Ground: warm cream with a fixed SVG grain
  (`body::before`, multiply, 7%); type and primary actions in warm near-black
  ink; ONE coral accent (`--color-accent`) for eyebrow dots, prices, the
  serif counterpoint; dark sections are warm charcoal with an apricot
  "moon". Typography adds **Fraunces** (variable, self-hosted via
  fontsource, latin-ext) as the display serif — the second headline line,
  pull quotes, section leads — next to Plus Jakarta Sans. Shell: sticky
  floating pill header (wordmark pill + nav pill, the quiz as the single
  dark pill), a two-column footer. Landing: hero collage of three tilted
  paper cards built from existing copy (patterns, one night-map segment,
  step 01; `lg:` only so the 360px gate never sees them), `BezelCard`
  became the paper card (`shadow-paper` / `shadow-paper-lg` tokens in
  `layout.css`), `CtaButton` the ink / apricot pill. Content pages, article
  cards, product cards, newsletter, cookie banner and chat launcher follow
  the same recipe. Colors live only in `sites/sleep.ts`; no copy changed.
- **Layout 2026-09-14 — the app is the repo root.** `apps/web/` is gone:
  `src/`, `static/`, `messages/`, `project.inlang/`, `drizzle/`, `e2e/`,
  `tests/`, `svelte.config.js`, `vite.config.ts`, `vercel.json` and the app's
  `package.json` (scripts + dependencies, merged into the workspace root)
  now live at the top level; the app's `scripts/` merged into the root
  `scripts/` next to `backup.sh` / `dev-run.sh`. The workspace is the root
  plus `packages/formcomp`. Why: Vercel's SvelteKit preset keys on
  `svelte.config.js` in the project's root directory — with the app under
  `apps/web` (Root Directory `apps/web`, install `cd ../.. && pnpm install`)
  environment-variable updates were not picked up by the build. Vercel
  project settings to change by hand: **Root Directory empty**, **Install
  Command default**; `ci.yml`'s `vercel build` already runs at the root. Lint
  and Tailwind source detection now start at the root, so `.prettierignore`,
  `eslint.config.js` and `layout.css` (`@source not`) exclude `packages/`,
  `.initialData/`, `content/` and `docs/`; the client CSS is byte-identical
  to the pre-move build. `pnpm check` / `pnpm test:unit` still recurse into
  formcomp (`pnpm -r --if-present`). Historical docs (`CHANGELOG`, `phases/`,
  `fixes/`, `next/`, audits) keep their `apps/web/` paths as written.

## Next (human launch items)

On `shopless` the shop items are gone: no Stripe keys or webhook, no Sameday
contract, no `S3_INVOICE_BUCKET`, no invoice series / VAT schedule / product
VAT rates. What remains:

1. **Wire the pipeline and watch the first Actions run** (upstream FIX-16/18):
   repo secrets with EXACTLY the names `deploy/sites.json` declares —
   `DIRECT_DATABASE_URL_SLEEP` (the UNPOOLED Neon URL), `VERCEL_PROJECT_ID_SLEEP`,
   plus the shared `VERCEL_TOKEN` / `VERCEL_ORG_ID`; the `production`
   environment; branch protection requiring `gate`. Then push and follow
   gate → migrate → deploy → `/api/health` showing the new commit
   (`DEPLOYMENT.md` §12 "Ordered deploy"). Node: the runners read
   `.node-version` (24).
2. **Vercel project settings** (§12): Root Directory EMPTY, Install Command
   default, automatic production deploys OFF, Build Command
   `pnpm db:status && pnpm build`, Node 24, `ENABLE_EXPERIMENTAL_COREPACK=1`,
   previews on a Neon branch.
3. **Env**: `RESEND_WEBHOOK_SECRET`, `ERROR_REPORT_URL` (warning only),
   `ADDRESS_HEADER` (+ `XFF_DEPTH`) on a live NODE deploy.
4. **`pnpm launch:check`**: a production env (`EMAIL_DRYRUN` not `false`, or
   the mock chat provider) fails unless `--allow-mock-providers` acknowledges
   a rehearsal. There is no Stripe or courier rule any more.
5. **Accounts and texts**: Resend domain + `EMAIL_DRYRUN=false`, an Anthropic
   key (or a conscious mock launch), the company / legal settings in
   `/admin/settings`, and the legal pages reviewed. **The seeded legal pages
   are create-only**, so production keeps its old shop wording ("Magazin",
   Stripe, delivery, returns) until it is edited in `/admin/pages`. The new
   defaults in `pages/seed-pages.ts` are the template for that edit.
6. **Affiliate links**: the advertiser's offer links carry
   `utm_source/medium/content` only, and the 33 night-map products point at
   plain `https://zenyth.ro/produse/<slug>/` URLs. Add the affiliate
   programme's own tracking parameter (in `trackedUrl`, or from a real
   network via `ADVERTISER_PROVIDER=http`) before the links earn anything.
   Ask the advertiser whether hotlinking their packshots is fine; if not, set
   `ADVERTISER_IMAGE_ORIGIN=none`.
7. Seven green nightly backups + one verified restore (`docs/RESTORE.md`).

## Rename — Somnul Contează on somnulconteaza.ro (2026-12-11)

**What changed**

- `src/lib/config/sites/sleep.ts`:
  - `name` is now `Somnul Contează` (with diacritics, two words);
  - `domain` changes from `better-sleep-v15.vercel.app` to `somnulconteaza.ro`;
  - `email.from` / `replyTo` are now `salut@somnulconteaza.ro`;
  - the welcome email's subject now uses the new name.
- `static/og-default.png`, the share card: the brand line now reads
  "SOMNUL CONTEAZĂ" and the footer reads `somnulconteaza.ro`; the rest of
  the card is unchanged. `scripts/og-default-image.sh` carries the same text.
  ImageMagick is not installed here, so the PNG was repainted in place
  rather than regenerated by the script.
- Examples and the test config now use the new domain: `.env.example`,
  `playwright.config.ts`, the advertiser README and `CLAUDE.md`.
- **Unchanged on purpose:**
  - storage bucket names (`deploy/sites.json`: `bettersleep-media`,
    `bettersleep-fiscal`), because they are live infrastructure;
  - test fixtures that use `bettersleep.ro` as an arbitrary example value;
  - history docs.

- **Landing, "Trei pași":** card 01 ("Testul") now carries an "Începe
  testul" button to `/quiz/arhetip-somn`. This adds a new message
  `home_steps_1_cta`, and the pinned deck copy
  (`landing-copy.pinned.json`) is updated with it. A new test in
  `landing-render.spec` checks that the button sits in card 01 and links to
  the quiz. Checked in the browser: clicking it opens the quiz, and the
  layout holds on desktop and mobile.

**To do outside the repository (launch)**

- On Vercel, add the `somnulconteaza.ro` domain and set `PUBLIC_SITE_URL` /
  `ORIGIN` to `https://somnulconteaza.ro`. `launch:check` now requires the
  `PUBLIC_SITE_URL` host to equal `somnulconteaza.ro`, so it will fail
  against the old `*.vercel.app` URL until then.
- Verify `somnulconteaza.ro` in Resend (SPF/DKIM) for `salut@`, and create
  the mailbox or forwarding for the reply-to address.
- Analytics: `PUBLIC_ANALYTICS_SITE_ID=somnulconteaza.ro`. The media domain,
  if used, becomes `media.somnulconteaza.ro`.

**Verification (2026-12-11, local 5434 stack only)**

- `pnpm lint`: pass. `pnpm check`: 0 errors / 0 warnings.
- `pnpm test:unit`: 1117 passed, 4 skipped, 1 failed. The failure is the
  same pre-existing HSTS test (root `.env`).
- Both builds exit 0.
- On the local server, the home page shows "Somnul Contează" 10 times and
  "Better Sleep" 0 times. The `<title>` is "Somnul Contează — …". Article
  ads carry `utm_source=somnulconteaza.ro`.
