/// <reference path="../pb_data/types.d.ts" />

// M40 — Saved-Run Collection (Run-Fortsetzen).
//
// Pro Spieler max 1 Record (unique-Constraint auf player_id). Client speichert
// bei jedem PRE_ROUND-Phasenstart automatisch, Continue-Klick lädt zurück.
// State ist eine JSON-Blob mit allen Manager-Feldern + Bench/Grid/Shop.
//
// Lessons learned (Snapshots/Runs Migrationen): Felder via fields.add(),
// Rules nach Constructor, AutodateField explizit, NumberField required:false
// wenn 0 ein gültiger Wert sein kann.

migrate((app) => {
    const usersCollection = app.findCollectionByNameOrId("users");

    const collection = new Collection({
        name: "saved_runs",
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

    // Voller SavedRunState.to_dict()-Output. Größenobergrenze: ein vollgebufftes
    // Endgame-Board mit Shop+Modifiers wird vermutlich unter 32 KiB liegen,
    // wir lassen Reserve.
    collection.fields.add(new JSONField({
        name: "state",
        required: true,
        maxSize: 131072,   // 128 KiB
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
        // UNIQUE — pro Spieler exakt 1 Save. PocketBase setzt es serverseitig
        // durch, doppelte Create-Versuche werfen 400.
        "CREATE UNIQUE INDEX `idx_saved_player` ON `saved_runs` (`player_id`)",
        // Cleanup-Filter.
        "CREATE INDEX `idx_saved_game_version` ON `saved_runs` (`game_version`)",
    ];

    // Rules — strikt eigener Spieler. Anders als runs ist saved_runs PRIVAT
    // (kein Leaderboard-Use-Case).
    collection.listRule = '@request.auth.id != "" && player_id = @request.auth.id';
    collection.viewRule = '@request.auth.id != "" && player_id = @request.auth.id';
    collection.createRule = '@request.auth.id != "" && ' +
                            '@request.body.player_id = @request.auth.id && ' +
                            '@request.body.schema_version >= 1 && ' +
                            '@request.body.game_version = "0.1.0"';
    collection.updateRule = '@request.auth.id != "" && player_id = @request.auth.id';
    collection.deleteRule = '@request.auth.id != "" && player_id = @request.auth.id';

    return app.save(collection);

}, (app) => {
    const collection = app.findCollectionByNameOrId("saved_runs");
    return app.delete(collection);
});
