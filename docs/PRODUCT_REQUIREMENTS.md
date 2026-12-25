# Product requirements — AI Student Assistant Premium Edition

## Confirmed product decisions
- Platforms: Android, Windows, Web.
- Design: Apple-inspired, clean, minimal, elegant; light and dark themes.
- Assistant personality: professional professor, friendly study companion, and adaptive tutor depending on study mode.
- Backend: Firebase plus secure Cloud Functions/Cloud Run services.
- Persistence: Firebase Authentication, Firestore, and Storage.
- AI providers: OpenRouter, Google Gemini, and Ollama, with provider/model selection.
- Document formats: PDF, DOCX, TXT, PPTX.
- Voice: full voice conversation with an AI tutor.
- Delivery: one complete source ZIP with setup documentation.

## Official challenges (C1–C16)
C1 Authentication; C2 theme toggle; C3 clear conversation; C4 copy responses; C5 timestamps; C6 suggested questions; C7 animated loading; C8 retry/edit; C9 subject selection; C10 study modes; C11 favourites; C12 conversation search; C13 font controls; C14 responsive layout; C15 Firebase chat history; C16 streaming responses. Existing implementations must be audited and upgraded, not assumed complete.

## Additional features (10)
1. AI quiz generator.
2. Flashcards.
3. Study planner.
4. PDF assistant.
5. Document summarizer.
6. Exam preparation.
7. Progress dashboard.
8. Full voice tutor.
9. Code assistant.
10. Learning memory.

## Acceptance criteria
Every feature needs functional UI, service integration, persistence where appropriate, loading/empty/error states, input validation, tests, and platform verification. Cloud-dependent functions require Firebase deployment and provider credentials supplied securely by the project owner.
