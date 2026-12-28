# قدراتك خطوة بخطوة — QuduratSteps (working name, final name last)

Copyright © SQUiDSAiF · Support: squidsaifsupport@gmail.com
Bundle: `com.abdulrahman.quduratsteps` · SwiftUI iPhone only · Arabic RTL first + English toggle · light/dark

Independent training app, **not affiliated with ETEC (Qiyas)**.

## Real core (offline-first)
- Onboarding: track, target, daily minutes, exam countdown, disclaimer
- Diagnostic 24 questions → weak spots + estimate
- Home: countdown + owl, today's path, mastery 8 skills, streak + freeze, friend challenge (code-based, no names/chat)
- Practice by skill easy→hard, feedback sheet, step explanation, common trap, written simple explanation, report-error (local + mailto)
- Mock: 5 sections × 24, 25 min/section, section lock, numbered bubbles, flag, results ring, verbal/quant split, review wrong, share card
- Mistake notebook with spaced repetition, streak celebration, confetti, haptics, spring motion
- Free limits enforced locally: diagnostic + 10 questions/day + 1 mock
- Paywall StoreKit 2 shape: SAR 19.99/mo, 39.99/3mo (best value), 89.99/yr; restore + close; graceful when products unavailable
- 240 original Arabic questions (30 per skill), each explanation + trap

## Honest placeholders / not done
- **Questions NOT teacher-reviewed yet** (`teacherApproved=false` in bank). Needs subject teacher review before official launch; admin panel/report queue backend not built.
- AI tutor NOT wired: "explain simpler" is written text per question, labeled as such. Backend (Cloudflare) + AI later.
- StoreKit products NOT created in App Store Connect yet; paywall handles unavailable gracefully.
- No backend/accounts/sync/analytics yet; all data local on device, delete-data in Settings.
- English UI toggle exists; question content is Arabic (English verbal bank is separate work).
- Final app name NOT chosen (name last); QuduratSteps is working name only.
- Legal pages (privacy/terms/support) not published yet.
- Tahsili not included yet (Qudurat first).

## Build
Manual GitHub Actions workflow `testflight.yml`: mode `compile` = unsigned simulator check; mode `upload` = signed TestFlight (needs shared stamp secrets + ASC record + profile for this bundle). Switch Mac runner labels if full. Never call shipped without `UPLOAD SUCCEEDED` + ASC verification.
