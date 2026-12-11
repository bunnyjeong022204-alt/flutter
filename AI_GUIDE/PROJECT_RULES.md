# Project rules

Hard constraints and working rules for every AI collaborator. Product requirements and the user's feature decisions live in the PRD ([`diary_and_picture_book_prd.md`](../diary_and_picture_book_prd.md)); this file does not repeat them.

## Must not change without the user

- Do not decide open product questions alone (PRD §10). Present options and let the user choose.
- Do not edit `lib/features/stitch/cross_stitch.dart` without explicit user direction.
- Do not bring back the telephone intro. The app starts on the garden gate.
- Preserve the README section titled “임시 결정”. It records early assumptions; newer user decisions in the PRD win when they differ.
- Do not pick the first diary volume's start date for the user.

## Cost

- The budget is 0 KRW, including model use. Never make paid Claude/OpenAI/Gemini API calls or add a paid fallback. The backend has no paid-AI path; do not describe one as something that could be switched on.
- Online chat uses only the user-approved Gemini free tier on Render, with no Google Cloud Billing account. The key is a Render secret (`GEMINI_API_KEY`), never in the app, an APK define, or the repository.
- AI pictures (user decision 2026-12-11) use only the Cloudflare Workers AI Free plan (`@cf/black-forest-labs/flux-1-schnell`), relayed by the backend (`backend/image_relay.py`, `POST /api/picture`). Keys are Render secrets (`CF_ACCOUNT_ID`, `CF_IMAGES_API_TOKEN`), separate from the chat key, never in the app or repository. The Cloudflare account must stay on the Free plan (Workers Paid bills overage). The server stops below the 10,000 Neurons/day free allocation, never retries, and has no paid or other-model fallback. On any failure the app shows the yarn drawing with a notice. No other paid/external image APIs; tests and checks must not call the real API.

## Privacy

- Records and photos stay on the device. Local storage is not encrypted; never call it secure or suitable for sensitive records.
- Photos and recorded audio are never sent to the backend or an AI API. Speech is recognized on the device only (no cloud fallback).
- What is sent and what Settings must disclose is defined in PRD §7. The web app's visit analytics (GTM) are not yet disclosed in Settings; the user will add that later.

## Working rules

- Before editing, read this folder (README, this file, PRODUCT_TERMS, CHANGELOG), the latest user request, the relevant PRD section, and the code you will change.
- After every repository edit, append an entry to `CHANGELOG.md` (format in `README.md`). Never rewrite earlier entries.
- Commit or push only when the user asks; push with `git push origin HEAD:main`. Never commit `.env`.
- Deploy the web app only from `main` (README “배포”). Two sessions deploying from different copies overwrite each other.
- Do not report checks you did not run as passed. Say what could not be tested (for example a real phone keyboard or a real Gemini key).
