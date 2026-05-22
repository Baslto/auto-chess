/// <reference path="../pb_data/types.d.ts" />

// v0.23+ Hooks-API. cronAdd-Signatur unverändert, aber DB-Queries laufen
// jetzt über $app.db().newQuery(...).execute().

const CURRENT_GAME_VERSION = "0.1.0";
const MAX_AGE_DAYS = 30;
const MAX_SNAPSHOTS_PER_PLAYER_PER_ROUND = 20;

// Alte / inkompatible Snapshots wegputzen. Cron in UTC.
cronAdd("cleanup_old_snapshots", "0 3 * * *", () => {
    // game_version + MAX_AGE_DAYS sind code-kontrollierte Konstanten,
    // kein User-Input → Inline-Interpolation OK, kein Injection-Risiko.
    const sql = `DELETE FROM snapshots
                 WHERE game_version != '${CURRENT_GAME_VERSION}'
                    OR created < datetime('now', '-${MAX_AGE_DAYS} days')`;
    $app.db().newQuery(sql).execute();
    console.log("[cleanup] purged old/incompatible snapshots");
});

// Pro (player_id, round) nur die N jüngsten behalten — limitiert Spam und
// hält den Pool frisch.
cronAdd("trim_per_player_per_round", "30 3 * * *", () => {
    const sql = `DELETE FROM snapshots
                 WHERE id IN (
                     SELECT id FROM (
                         SELECT id,
                                ROW_NUMBER() OVER (
                                    PARTITION BY player_id, round
                                    ORDER BY created DESC
                                ) AS rn
                         FROM snapshots
                     )
                     WHERE rn > ${MAX_SNAPSHOTS_PER_PLAYER_PER_ROUND}
                 )`;
    $app.db().newQuery(sql).execute();
    console.log("[cleanup] trimmed per-player-round count");
});

// M38 — Run-History: nur bei game_version-Mismatch löschen. Keine
// Zeit-/Anzahl-Caps (User-Anforderung: unbegrenzte History pro Spieler).
cronAdd("cleanup_runs_game_version", "0 4 * * *", () => {
    const sql = `DELETE FROM runs
                 WHERE game_version != '${CURRENT_GAME_VERSION}'`;
    $app.db().newQuery(sql).execute();
    console.log("[cleanup] purged runs with stale game_version");
});

// M40 — Saved-Runs: identisch zu runs, nur bei game_version-Mismatch löschen.
// Aktive Saves laufender Spieler bleiben unberührt.
cronAdd("cleanup_saved_runs_game_version", "30 4 * * *", () => {
    const sql = `DELETE FROM saved_runs
                 WHERE game_version != '${CURRENT_GAME_VERSION}'`;
    $app.db().newQuery(sql).execute();
    console.log("[cleanup] purged saved_runs with stale game_version");
});
