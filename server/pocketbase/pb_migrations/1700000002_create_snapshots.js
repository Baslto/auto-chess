/// <reference path="../pb_data/types.d.ts" />

// PocketBase v0.23+ JS-Migration-API.
// Doku: https://pocketbase.io/docs/js-migrations/ und https://pocketbase.io/jsvm/
//
// Lessons learned beim Upgrade von v0.22 auf v0.38:
//  - `new XxxField(...)` im Collection-Constructor `fields: [...]` wird in
//    v0.38 verschluckt (Felder werden nicht persistiert, nur `id` bleibt).
//    Stattdessen: Collection mit minimalem Constructor anlegen, dann
//    Felder einzeln über `collection.fields.add(new XxxField(...))`.
//  - Rules ebenso erst nach dem Constructor zuweisen (sonst auf null reduziert).
//  - Auto-Date-Felder (`created`, `updated`) müssen explizit als
//    `AutodateField` deklariert werden, sonst kein Sort/Filter darauf.

migrate((app) => {
    const usersCollection = app.findCollectionByNameOrId("users");

    const collection = new Collection({
        name: "snapshots",
        type: "base",
    });

    // Owner — Relation zur users-Collection, mit Cascade-Delete.
    collection.fields.add(new RelationField({
        name: "player_id",
        required: true,
        collectionId: usersCollection.id,
        cascadeDelete: true,
        minSelect: 1,
        maxSelect: 1,
    }));

    // Runde 1-30 (Game-Design-Cap).
    collection.fields.add(new NumberField({
        name: "round",
        required: true,
        min: 1,
        max: 30,
        onlyInt: true,
    }));

    // Snapshot-Schema-Version (siehe scripts/data/ghost_snapshot.gd).
    collection.fields.add(new NumberField({
        name: "schema_version",
        required: true,
        min: 1,
        max: 1000,
        onlyInt: true,
    }));

    // Spiel-Version — wird vom Cron-Cleanup zur Filterung genutzt.
    collection.fields.add(new TextField({
        name: "game_version",
        required: true,
        min: 1,
        max: 32,
    }));

    // Voller GhostSnapshot.to_dict()-Output, max 64 KiB.
    collection.fields.add(new JSONField({
        name: "data",
        required: true,
        maxSize: 65536,
    }));

    // Auto-Date-Felder — sonst kein Sort/Filter auf created/updated.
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
        "CREATE INDEX `idx_snap_round_ver` ON `snapshots` (`round`, `game_version`)",
        "CREATE INDEX `idx_snap_player`    ON `snapshots` (`player_id`)",
        "CREATE INDEX `idx_snap_created`   ON `snapshots` (`created`)",
    ];

    // Rules erst nach Constructor — siehe Lessons-Kommentar.
    collection.listRule = '@request.auth.id != ""';
    collection.viewRule = '@request.auth.id != ""';
    collection.createRule = '@request.auth.id != "" && ' +
                            '@request.body.player_id = @request.auth.id && ' +
                            '@request.body.schema_version = 1 && ' +
                            '@request.body.game_version = "0.1.0" && ' +
                            '@request.body.round >= 1 && @request.body.round <= 30';
    collection.updateRule = null;
    collection.deleteRule = null;

    return app.save(collection);

}, (app) => {
    const collection = app.findCollectionByNameOrId("snapshots");
    return app.delete(collection);
});
