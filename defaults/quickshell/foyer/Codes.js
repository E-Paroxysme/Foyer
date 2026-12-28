.pragma library
// Géré par Foyer. Code de vérification dans une notification (SMS, mail,
// téléphone par KDE Connect) : c'est lui que propose le bouton « Copier 482913 ».
// Il faut un mot qui l'annonce (code, OTP, vérification…) : un numéro de
// commande, un code postal ou une date ne sont pas des codes. Dans le doute,
// rien : un bouton faux est pire que pas de bouton. Essais : tests/codes.test.js

// Ce qui ressemble à un code sans en être un, retiré avant de chercher
var FAUX = [
    /https?:\/\/\S+/gi,
    /\bcode[\s-]*(?:postal|promo\w*|barres?|parrain\w*|article|r[ée]duction|avantage|cadeau)\s*(?:est|:)?\s*[\w-]+/gi,
    /\b(?:commande|facture|colis|suivi|dossier|contrat|client|r[ée]f[ée]rence|r[ée]f|order|invoice|tracking|ticket)\b\s*(?:n[°ºo]\.?|num[ée]ro|number|#|:)*\s*[A-Z-]*\d[\w-]*/gi,
    /\b\d{1,2}[\/.-]\d{1,2}[\/.-]\d{2,4}\b/g,             // date
    /(?:\+33|\b0)\s?\d(?:[\s.-]?\d{2}){4}\b/g,            // téléphone
    /\b\d+(?:[.,]\d+)?\s?(?:€|\$|£|eur\b|euros?\b)/gi     // prix
];
var ANNONCE = /(?:^|[^a-zà-ÿ])(codes?|otp|pin|passcode|v[ée]rification|verify|authentification|mot de passe (?:à usage )?unique)(?![a-zà-ÿ])/gi;
var CHIFFRES = /(^|[^\w.,-])(?:[A-Z]{1,2}-)?(\d{3}[ -]\d{3}|\d{2} \d{2} \d{2}|\d{4,8})(?![\w-]|[.,]\d| ?\d)/g;
var MELANGE = /\b(?:codes?|otp|passcode)\b[^.!?\n]{0,40}?(?:\b(?:est|is)\b|:)\s*([A-Z0-9]{5,8})(?![\w-])/i;

// (matchAll n'existe pas dans le moteur JavaScript de Qt)
function toutes(re, t) {
    const res = [];
    let m;
    re.lastIndex = 0;
    while ((m = re.exec(t)) !== null)
        res.push(m);
    return res;
}

function trouver(texte) {
    let t = String(texte || "").replace(/<[^>]*>/g, " ").replace(/[\u00a0\u202f]/g, " ");
    for (const f of FAUX)
        t = t.replace(f, " ");
    const mots = [];
    for (const m of toutes(ANNONCE, t))
        mots.push(m.index + m[0].length);
    if (mots.length === 0)
        return "";
    // Le nombre le plus proche d'un mot qui l'annonce : après (120 caractères
    // au plus), sinon juste avant (« 482913 est votre code »)
    let choix = "", mieux = 1e9;
    for (const m of toutes(CHIFFRES, t)) {
        const debut = m.index + m[1].length, fin = m.index + m[0].length;
        const code = m[2].replace(/[ -]/g, "");
        for (const p of mots) {
            const d = debut >= p ? debut - p : (p - fin) * 2;
            if (d > 120)
                continue;
            // Année seule : seulement collée à l'annonce (« code : 2026 »)
            if (/^(?:19|20)\d\d$/.test(code) && !(debut >= p && d <= 8))
                continue;
            if (d < mieux) {
                mieux = d;
                choix = code;
            }
        }
    }
    if (choix)
        return choix;
    // Lettres et chiffres mêlés, en majuscules : « Votre code : A7K9Q2 »
    const x = t.match(MELANGE);
    return x && /\d/.test(x[1]) && /[A-Z]/.test(x[1]) && x[1] === x[1].toUpperCase() ? x[1] : "";
}
