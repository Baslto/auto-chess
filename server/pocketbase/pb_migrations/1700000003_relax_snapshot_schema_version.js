/// <reference path="../pb_data/types.d.ts" />

// Snapshots-Schema wurde clientseitig auf v2 gebumpt — die ursprüngliche
// createRule pinnt aber noch auf `= 1`. Dadurch werden alle Uploads aus
// aktuellen Clients mit 400 abgewiesen. Schema-Validation findet ohnehin
// clientseitig statt (GhostSnapshot.is_compatible() prüft Version + Game-
// Version beim Fetch), die Server-Rule braucht den engen Pin nicht.

migrate((app) => {
    const collection = app.findCollectionByNameOrId("snapshots");
    collection.createRule = '@request.auth.id != "" && ' +
                            '@request.body.player_id = @request.auth.id && ' +
                            '@request.body.schema_version >= 1 && ' +
                            '@request.body.game_version = "0.1.0" && ' +
                            '@request.body.round >= 1 && @request.body.round <= 30';
    return app.save(collection);

}, (app) => {
    const collection = app.findCollectionByNameOrId("snapshots");
    collection.createRule = '@request.auth.id != "" && ' +
                            '@request.body.player_id = @request.auth.id && ' +
                            '@request.body.schema_version = 1 && ' +
                            '@request.body.game_version = "0.1.0" && ' +
                            '@request.body.round >= 1 && @request.body.round <= 30';
    return app.save(collection);
});
