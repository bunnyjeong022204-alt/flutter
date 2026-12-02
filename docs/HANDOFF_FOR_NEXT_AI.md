# Night Call — implementation handoff for the next AI

> **Superseded.** The product spec is now `../diary_and_picture_book_prd.md`. Where they differ, follow the PRD. This file is kept for the telephone pose math and the earlier visual direction. File paths below refer to the old zip bundle.

## Product concept
Night Call is a mobile-first (with web support) reflective chat experience framed as a nightly phone call. The user receives or places a call on a vintage rotary telephone, talks with an AI companion, and the day's memory is represented as one stitch in a cross-stitch archive.

## What to preserve from the user's direction
1. **Photorealism is essential.** Do not use cartoon phones, generic outline icons, flat emoji, or obviously vector-looking objects as the dominant visual language. The phone, paper, metal, clips, and printed ephemera should look tangible and photographic.
2. **Intro telephone:** isolated black vintage rotary telephone with transparent background. Tap the phone to answer. The telephone body must remain still. Only the handset lifts up and tilts to the left, as though a real receiver is being picked up. The coil cord should respond naturally if feasible.
3. **Paper chat:** the conversation screen background itself should have a visible but subtle paper texture. Messages should look like small physical memo slips, with fine grain, fibers, slightly irregular alignment/rotation, and soft contact shadows. Prioritize legibility.
4. **Fonts (two families, do not substitute):**
   - **에이투지체 (A2Z)** is for the whole call screen (updated by the user): header timer and state, buttons, tooltips, toast, note, message slips, date stamp and input. Files: `assets/fonts/a2z_regular.ttf`, `a2z_bold.ttf`.
   - **느좋체** (`assets/fonts/neujot_*.ttf`) is for screens outside the call, such as the record card. Do not use it on the call screen.
   - In Flutter, 느좋체 is the ThemeData default and the call screen overrides it with A2Z.
5. **AI voice:** always use Korean honorific speech (존댓말), warm and calm. Example opening: “여보세요? 오늘 하루는 어떠셨어요?” Ask only one question at a time. Avoid judgment or lecturing. Use “먼저 끊을게요. 편안한 밤 보내세요.” as a possible ritual closing.
6. **No Night Call heading in chat.** Do not display the product name as a chat title or inside the conversation UI.
7. **Sound:** never autoplay. Sound starts only after the user explicitly turns it on. The initial handset pickup interaction may play a short connection sound if sound is enabled.

## Current files
- `preview/index.html`: current self-contained HTML prototype. Open it directly in a desktop browser.
- `assets/phone/`: telephone layers (updated 2026-12-01 from a new user-supplied photo). All three share one 1260×1010 canvas, so they line up with no offsets:
  - `telephone_body_transparent.png`: body + table part of the coil cord. Never moves.
  - `telephone_handset_transparent.png`: handset. The image itself is the **lifted** pose (picked up).
  - `telephone_cord_transparent.png`: the hanging upper coil segment between handset and table loop. It stretches to follow the handset.
  - `*.webp`: web copies at 0.7× (882×707). Same layout.
  - Draw order: cord → body → handset.

### Telephone pose math (same as `preview/index.html`)
All values are in 1260×1010 canvas pixels; multiply translations by `displayWidth / 1260`.
- Handset pivot `C = (408, 306)`.
- **Resting on the cradle (idle/ringing):** rotate the handset +42° (clockwise) around C, then translate by (400, 34).
- **Picked up:** identity (no transform), which matches the original photo.
- Answer animation: interpolate angle and translation from rest to identity with easeOutBack (~760 ms), plus an upward arc of `sin(π·t)·70px`.
- Ringing: while idle, add a 14 Hz buzz in two bursts (0.45 s on, 0.2 s gap, 0.45 s on, 1.6 s pause): up to ±1.1° rotation and up to −5 px lift.
- Cord: the bottom point `BOT = (162, 770)` stays fixed. The top point `ATT = (94, 577)` is where the cord meets the handset. Transform it with the handset's transform to get ATT'. Then apply `M = R(angle(ATT'−BOT)) · diag(|ATT'−BOT| / |ATT−BOT|, 1) · R(−angle(ATT−BOT))` around BOT to the cord layer. The coil stretches along its own axis.
- In Flutter, use a `Stack` of three `Transform(transform: Matrix4…, alignment: Alignment.topLeft)` widgets driven by one `AnimationController`.
- `assets/textures/`: paper background texture samples.
- `assets/fonts/`: supplied fonts, TTF and WOFF2.
- `flutter_stage2_reference/`: early Flutter scaffold from the first implementation pass. It predates the updated photorealistic art direction; use as code reference, not as visual source of truth.

## Current prototype behavior and limitations
- Intro telephone tap changes to the chat view.
- Speaker control is opt-in.
- Chat input supports send/Enter and shows a locally simulated polite response.
- Replies come from a Python backend (`backend/` in the repo; see `backend/README.md`). Without an API key it runs in a labeled **mock mode** (canned replies, UI shows "개발용 임시 응답 모드"). With `ANTHROPIC_API_KEY` or `OPENAI_API_KEY` in `backend/.env` it calls the real LLM. The key never reaches the browser.
- The chat client must be opened from the server (`http://127.0.0.1:8000`), not by double-clicking the HTML file.
- The HTML prototype is self-contained; font and visual assets are embedded.
- There is no production persistence, authentication, database, A2UI protocol transport, streaming, push, or real audio file yet. The backend is stateless: the client sends the whole message history each turn.

## Implementation plan
### First: inspect the target repository
- Read the existing README, pubspec, route structure, and app entry point.
- Keep its existing architecture and naming where reasonable; do not replace the whole repository with this handoff bundle.
- Add these assets in the project's established asset paths and declare them in `pubspec.yaml`.

### Flutter UI
- Implement separate widgets/layers for telephone body and handset.
- Keep body position/scale stable during answer animation; animate the handset only (lift upward and rotate left) using a curved spring-like transition.
- Add subtle receiver shadow and cord motion without distorting the base.
- Use 느좋체 as the ThemeData default and 에이투지체 for the whole call screen.
- Create a paper texture layer with low-opacity grain; keep text contrast readable.
- Use paper slip message widgets, one style for bot and a distinct memo-paper treatment for user messages.
- Remove all “Night Call” text from the chat screen.
- Make every send control work; do not clear text unless it was actually appended to the message list. Add a loading/reply state for async model calls and error handling.

### Chat / AI
- For initial integration, make the chat interface provider-agnostic behind a `ChatRepository` / `LLMProvider` abstraction.
- Enforce honorific Korean in the agent system prompt and include opening/closing rituals.
- Keep each turn concise; one question at a time.
- AI-generated responses must not be represented as real until an actual provider is connected. Keep a clear development/mock mode.

### Later stages
- Connect A2UI v1.0 through an allowlisted custom component catalog (StitchMeter, TicketChoice, StickerChip, ClipCollage, IndexTabCard, DialPicker, StitchCalendar, StudStamp). Only emit components when structured interaction is useful; max 1–2 per assistant response. Return component actions/events to the agent.
- Add secure account-scoped persistence for call summaries, mood/energy, photos, and stitch-calendar data. Include export/delete functionality.
- Add scheduled push notifications and deep-link to the incoming-call screen. Do not autoplay sound from a push.

## Acceptance checklist for the next implementation
- [ ] Telephone has transparent background; no white rectangle or photo backdrop.
- [ ] On tap, the handset alone lifts from the cradle to the upper-left; phone body remains still; the cord follows the handset.
- [ ] Intro is visually dominated by a realistic black rotary phone.
- [ ] Chat background visibly reads as paper, not a flat mint fill.
- [ ] Message slips feel physical but remain easy to read.
- [ ] 에이투지체 renders everywhere on the call screen; 느좋체 is not used there.
- [ ] All AI messages use polite Korean speech.
- [ ] “Night Call” is absent from chat header and chat content.
- [ ] Send works by button and Enter; messages appear immediately and failures preserve typed text.
- [ ] Sound is off by default and only plays after explicit opt-in.
- [ ] Mock responses are clearly separated from production LLM integration.
