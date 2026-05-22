/// <reference path="../pb_data/types.d.ts" />

// PocketBase v0.23+ JS-Migration-API.
// Doku: https://pocketbase.io/docs/js-migrations/ und https://pocketbase.io/jsvm/
//
// Felder werden über typisierte Konstruktoren angelegt (TextField,
// NumberField, RelationField, JSONField, …) — plain Object-Literals werden
// von `fields.add()` zur Laufzeit zurückgewiesen.

migrate((app) => {
    const collection = app.findCollectionByNameOrId("users");

    // display_name — kurz, alphanumerisch + Unterstrich, 1-32 Zeichen.
    collection.fields.add(new TextField({
        name: "display_name",
        required: true,
        presentable: true,
        min: 1,
        max: 32,
        pattern: "^[A-Za-z0-9_]+$",
    }));

    // country_code — ISO-3166-1 alpha-2, optional.
    collection.fields.add(new TextField({
        name: "country_code",
        required: false,
        min: 2,
        max: 2,
        pattern: "^[A-Z]{2}$",
    }));

    // Anonyme Account-Anlage durch jeden erlaubt; Lesen/Ändern nur durch
    // den User selbst. (Snapshots erlauben über die snapshots-Collection
    // separat fremdes Lesen.)
    collection.createRule = "";
    collection.listRule   = 'id = @request.auth.id';
    collection.viewRule   = 'id = @request.auth.id || @request.auth.id != ""';
    collection.updateRule = 'id = @request.auth.id';
    collection.deleteRule = null;

    return app.save(collection);

}, (app) => {
    const collection = app.findCollectionByNameOrId("users");
    collection.fields.removeByName("display_name");
    collection.fields.removeByName("country_code");
    collection.createRule = null;
    collection.listRule = null;
    collection.viewRule = null;
    collection.updateRule = null;
    return app.save(collection);
});
