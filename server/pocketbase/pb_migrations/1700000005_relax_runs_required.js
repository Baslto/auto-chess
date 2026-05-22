/// <reference path="../pb_data/types.d.ts" />

// PocketBase v0.23+ NumberField + required:true wertet 0 als "blank" aus
// (ozzo-validation IsZero-Logik). Bei legitimen Defeat-Records ist aber
// wins=0, prestige=0, gold_remaining=0 und sogar run_id=0 möglich — und
// final_board=[] wenn der Spieler vor dem Tod alle Units verkauft hat.
//
// Lösung: required runter bei den vier Feldern wo Null/Leer ein gültiger
// Spielzustand ist. Die createRule + die Min/Max-Constraints + die fix
// definierten Field-Typen reichen für Daten-Integrität.
//
// player_level (min:1) und final_round (min:1) bleiben required — Null wäre
// dort logisch unmöglich. result (Text min:1) bleibt required ebenfalls.

migrate((app) => {
    const collection = app.findCollectionByNameOrId("runs");

    // Felder ersetzen — PB v0.23+ Migration-Pattern. `runs` ist noch leer
    // (Deployment-Folge-Migration), kein Datenverlust.
    const relaxFields = ["run_id", "wins", "gold_remaining", "prestige", "final_board"];
    for (const name of relaxFields) {
        collection.fields.removeByName(name);
    }

    collection.fields.add(new NumberField({
        name: "run_id",
        min: 0,
        onlyInt: true,
    }));

    collection.fields.add(new NumberField({
        name: "wins",
        min: 0,
        max: 30,
        onlyInt: true,
    }));

    collection.fields.add(new NumberField({
        name: "gold_remaining",
        min: 0,
        onlyInt: true,
    }));

    collection.fields.add(new NumberField({
        name: "prestige",
        min: 0,
        max: 15,
        onlyInt: true,
    }));

    collection.fields.add(new JSONField({
        name: "final_board",
        maxSize: 65536,
    }));

    return app.save(collection);

}, (app) => {
    const collection = app.findCollectionByNameOrId("runs");

    const relaxFields = ["run_id", "wins", "gold_remaining", "prestige", "final_board"];
    for (const name of relaxFields) {
        collection.fields.removeByName(name);
    }

    collection.fields.add(new NumberField({
        name: "run_id",
        required: true,
        min: 0,
        onlyInt: true,
    }));

    collection.fields.add(new NumberField({
        name: "wins",
        required: true,
        min: 0,
        max: 30,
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

    collection.fields.add(new JSONField({
        name: "final_board",
        required: true,
        maxSize: 65536,
    }));

    return app.save(collection);
});
