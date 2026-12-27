# Voiceover script — مطعم الحجي — "الطعم اللي يستاهل ترجعله"

**Voice:** Iraqi Arabic, male, warm and confident, commercial delivery. Slow and cinematic, with no exaggeration.
**Engine:** ElevenLabs, model `eleven_v4`, voice "Sarmad – Warm Iraqi Arabic Voice" (Baghdadi accent, a library voice made for commercials).
Backup voices: "Mohammed – Deep Narrator" (deep Iraqi), "مؤمل العباس" (Iraqi, advertising).

| Cue (sec) | Scene | Line | Direction |
|---|---|---|---|
| 00:00.35 | 1. The hook | مو كل جوع... ينحل بأي وجبة. | Low and close, almost a whisper, curious |
| 00:05.30 | 2. The craving | أكو طعم يخليك ترجع... وأكو مكان، من تجربه، تعرف ليش تحبه. | Warmer, gradually rising |
| 00:14.40 | 3. The craft | من أول تحضيرة... لآخر لقمة... التفاصيل، هي اللي تصنع الفرق. | Calm confidence, stress on «التفاصيل» |
| 00:27.40 | 4. The food explosion | لأنك تستاهل طعم يفتح النفس... ويخليك تريد بعد. | Higher energy, a smile in the voice |
| 00:43.90 | 5. Brand reveal | مطعم الحجي... الطعم اللي يستاهل ترجعله. | Slow and proud, a pause after «الحجي» |
| 00:48.20 | 5. Call to action | اطلب هسه... وخلي الباقي علينا. | Friendly and direct |

The cue times are kept in `src/timeline.json` (`vo`). `audio/mix.py` splits the recorded take on
its pauses, places each phrase on its cue and ducks the music by 9 dB under the voice.

## Text sent to the TTS engine
```
[warm, confident, slow cinematic delivery] مو كل جوع... ينحل بأي وجبة.
[pause] أكو طعم يخليك ترجع... وأكو مكان، من تجربه، تعرف ليش تحبه.
[pause] من أول تحضيرة... لآخر لقمة... التفاصيل، هي اللي تصنع الفرق.
[pause] لأنك تستاهل طعم يفتح النفس... ويخليك تريد بعد.
[pause] مطعم الحجي... الطعم اللي يستاهل ترجعله.
[pause] اطلب هسه... وخلي الباقي علينا.
```
No discounts, delivery promises or offers were added. The phone number shown on screen,
07700240001, is the restaurant's own number as supplied by the client.
