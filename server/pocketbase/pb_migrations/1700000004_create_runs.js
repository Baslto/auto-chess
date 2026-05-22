/// <reference path="../pb_data/types.d.ts" />

// M38 — Run-History Collection.
//
// Stores one record per completed run (victory or defeat). Final board with
// aggregated modifiers (Schema v4) lives in `final_board` JSON. List/View
// rules permissive (any authed user) so a future leaderboard works without
// schema migration; Create rule is strict (own player_id only). No
// Update/Delete from clients.
//
// PocketBase v0.23+ JS-Migration-API. Lessons learned (see snapshots
// migration): Collection-Constructor minimal halten, Felder einzeln per
// fields.add(), Rules nach Constructor zuweisen.

migrate((app) => {
    const usersCollection = app.findCollectionByNameOrId("users");

    const collection = new Collection({
        name: "runs",
        type: "base",
    });

    collection.fields.add(new RelationField({
        name: "player_id",
        required: true,
        collectionId: usersCollection.id,
        cascadeDelete: true,
        minSelect: 1,
        maxSelect: 1,
    }));

    // Client-vergeben, nicht global eindeutig. Mehrere Spieler haben
    // unabhängig voneinander run_id=1 als ersten Run.
    collection.fields.add(new NumberField({
        name: "run_id",
        required: true,
        min: 0,
        onlyInt: true,
    }));

    collection.fields.add(new NumberField({
        name: "final_round",
        required: true,
        min: 1,
        max: 30,
        onlyInt: true,
    }));

    // Enum-Pflicht-Werte werden via createRule (regex/equality) erzwungen.
    collection.fields.add(new TextField({
        name: "result",
        required: true,
        min: 1,
        max: 16,
    }));

    collection.fields.add(new NumberField({
        name: "wins",
        required: true,
        min: 0,
        max: 30,
        onlyInt: true,
    }));

    collection.fields.add(new NumberField({
        name: "player_level",
        required: true,
        min: 1,
        max: 10,
        onlyInt: true,
    }));

    collection.fields.add(new NumberField({
        name: "gold_remaining",
        required: true,
        min: 0,
        onlyInt: true,
    }));

    collection.fields.add(new NumberField({
        name: "prestige",
        required: true,
        min: 0,
        max: 15,
        onlyInt: true,
    }));

    // Array von GhostUnit-Dicts (Schema v4 — modifiers als Dict).
    collection.fields.add(new JSONField({
        name: "final_board",
        required: true,
        maxSize: 65536,
    }));

    collection.fields.add(new TextField({
        name: "game_version",
        required: true,
        min: 1,
        max: 32,
    }));

    collection.fields.add(new NumberField({
        name: "schema_version",
        required: true,
        min: 1,
        max: 1000,
        onlyInt: true,
    }));

    collection.fields.add(new AutodateField({
        name: "created",
        onCreate: true,
    }));
    collection.fields.add(new AutodateField({
        name: "updated",
        onCreate: true,
        onUpdate: true,
    }));

    collection.indexes = [
        // Pro Spieler chronologisch — History-Liste.
        "CREATE INDEX `idx_runs_player_created` ON `runs` (`player_id`, `created`)",
        // Cleanup-Filter.
        "CREATE INDEX `idx_runs_game_version` ON `runs` (`game_version`)",
        // Vorbereitet für Best-Prestige-Leaderboard (sehr günstig anzulegen jetzt).
        "CREATE INDEX `idx_runs_prestige_created` ON `runs` (`prestige`, `created`)",
    ];

    // Rules — read offen für authed, write strikt auf eigenen player_id.
    // schema_version als >= damit clientseitige Bumps nicht durch Server-Pin
    // brechen; Schema-Validation findet ohnehin clientseitig statt.
    collection.listRule = '@request.auth.id != ""';
    collection.viewRule = '@request.auth.id != ""';
    collection.createRule = '@request.auth.id != "" && ' +
                            '@request.body.player_id = @request.auth.id && ' +
                            '@request.body.schema_version >= 1 && ' +
                            '@request.body.game_version = "0.1.0" && ' +
                            '@request.body.final_round >= 1 && ' +
                            '@request.body.final_round <= 30 && ' +
                            '(@request.body.result = "victory" || @request.body.result = "defeat")';
    collection.updateRule = null;
    collection.deleteRule = null;

    return app.save(collection);

}, (app) => {
    const collection = app.findCollectionByNameOrId("runs");
    return app.delete(collection);
});
