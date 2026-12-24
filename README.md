---
title: Chess Agent
emoji: ♟️
colorFrom: indigo
colorTo: gray
sdk: docker
app_port: 7860
pinned: false
---

# Chess Agent (serving)

Minimal HTTP service that serves a personal chess move-prediction model
(neural net + shallow negamax search) so a "play chess vs me" feature on a
portfolio website can request the agent's next move. This Space holds only
the trained checkpoint and the serving code -- no training data, training
scripts, or evaluation tooling. For the full research/training pipeline,
docs, and dataset-processing code, see
[081rishu/chess_agent](https://github.com/081rishu/chess_agent) on GitHub.

Stateless by design: every request carries the full list of moves played so
far (as UCI strings, from the starting position); the server replays them
onto a fresh board and returns the agent's chosen reply. No per-game state
is kept server-side.

## Endpoints

- `GET /health` -- readiness check. Returns `{"status": "ok", "device": "cpu"}`
  once the model is loaded.
- `POST /move` -- request body `{"moves": ["e2e4", "e7e5"], "top_k": 10, "depth": 2}`
  (`moves` required, `[]` for the first move of a game; `top_k` clamped to
  1-20, `depth` clamped to 0-3, both optional). Example response:

  ```json
  {
    "move": "g1f3",
    "san": "Nf3",
    "fen_after": "rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 1 2",
    "game_over": false,
    "outcome": null
  }
  ```

  Returns HTTP 400 if `moves` contains an illegal move, or if the position
  is already game-over after replaying `moves`; HTTP 422 if `top_k`/`depth`
  are out of range.

## Configuration

Set `CHESS_AGENT_ALLOWED_ORIGINS` as a Space secret/variable (comma-separated
origins) to the real portfolio domain(s) in production -- it defaults to
`"*"`, which lets any website call this API from a browser and should not be
left as-is once this is deployed for real use.

## Local build/run

```bash
docker build -t chess-agent-space .
docker run -p 7860:7860 chess-agent-space
curl http://127.0.0.1:7860/health
curl -X POST http://127.0.0.1:7860/move -H "Content-Type: application/json" -d '{"moves": []}'
```
