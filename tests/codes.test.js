// Codes de vérification (Codes.js) : node tests/codes.test.js
const fs = require("fs"), path = require("path"), assert = require("assert");
const src = fs.readFileSync(path.join(__dirname, "../defaults/quickshell/foyer/Codes.js"), "utf8").replace(/^\.pragma library/, "");
const trouver = new Function(src + "\nreturn trouver;")();
const essais = {
    "Votre code est 482913": "482913",
    "482913 est votre code de vérification": "482913",
    "1234 est votre code Amazon": "1234",
    "G-482913 is your Google verification code": "482913",
    "Your code: 12 34 56": "123456",
    "Code 482-913. Ne le partagez pas.": "482913",
    "Ne partagez jamais ce code. 7391": "7391",
    "Votre code confidentiel de vérification à saisir sur votre écran afin d'accéder à votre espace : 4829": "4829",
    "Votre code : A7K9Q2": "A7K9Q2",
    "Votre code est : 2026": "2026",
    "Commande 40218833 : votre code de retrait est 5521": "5521",
    "Paiement de 1250 € : code 77120934, valable 15 minutes": "77120934",
    "Code valable jusqu'au 28/12/2026 : 640218": "640218",
    // Pas des codes
    "Votre code d'accès --- Vous trouverez ci-dessous le code confidentiel de vérification à saisir sur votre écran. Ce code est valable pendant 15 minutes. Si vous n'êtes pas": "",
    "Code postal 25000 Besançon": "",
    "Profitez du code promo NOEL2026": "",
    "Confirmation de votre commande 40218833": "",
    "Facture 123456, merci": "",
    "Rappelez le 03 81 12 34 56 pour votre code": "",
    "Le code de la route change en 2027": "",
    "Votre code : BONJOUR": "",
    "": ""
};
for (const [texte, attendu] of Object.entries(essais))
    assert.strictEqual(trouver(texte), attendu, texte);
console.log("Codes : " + Object.keys(essais).length + " messages.");
