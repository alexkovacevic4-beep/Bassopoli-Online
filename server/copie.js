'use strict';
/*
 * Le copie di sicurezza delle partite. Il server su internet gratuito si addormenta e dimentica i file:
 * ogni giocatore tiene quindi sul suo PC una copia della partita e la riporta quando rientra.
 * È cifrata con la chiave del server: chi la tiene non può né leggere i mazzi né cambiarsi i soldi.
 */
const crypto = require('crypto');
const zlib = require('zlib');

function creaCopie(segreto) {
  const chiave = crypto.createHash('sha256').update(String(segreto)).digest();
  return {
    chiudi(d) {
      const iv = crypto.randomBytes(12), c = crypto.createCipheriv('aes-256-gcm', chiave, iv);
      const corpo = Buffer.concat([c.update(zlib.deflateRawSync(JSON.stringify(d))), c.final()]);
      return Buffer.concat([iv, c.getAuthTag(), corpo]).toString('base64');
    },
    /** Restituisce la partita, o null se la copia è rovinata, falsa o di un altro server. */
    apri(testo) {
      try {
        const b = Buffer.from(String(testo), 'base64'), d = crypto.createDecipheriv('aes-256-gcm', chiave, b.subarray(0, 12), { authTagLength: 16 });
        d.setAuthTag(b.subarray(12, 28));
        return JSON.parse(zlib.inflateRawSync(Buffer.concat([d.update(b.subarray(28)), d.final()]), { maxOutputLength: 1 << 20 }));
      } catch { return null; }
    }
  };
}
module.exports = { creaCopie };
