"""Costruisce i suoni del gioco in gioco/audio. Serve Python con numpy:  python disegni/suoni.py [nome ...]
Niente registrazioni: colpi, vetri, vapore e fisarmonica sono calcolati. La musica esce in .wav:
disegni/suoni-mp3.ps1 la comprime."""
import os, sys, wave
import numpy as np
SR = 44100
QUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'gioco', 'audio')
R = np.random.default_rng(26)

# ---------- attrezzi ----------
def T(s): return np.arange(int(s * SR)) / SR
def vuoto(s): return np.zeros(int(s * SR))
def metti(x, y, quando, forte=1.0):
    i = int(quando * SR); n = min(len(y), len(x) - i)
    if n > 0: x[i:i + n] += y[:n] * forte
    return x
def banda(x, basso, alto, dolce=0.35):
    """Lascia passare solo da `basso` ad `alto` Hz, con i bordi morbidi. È circolare: un rumore ciclico resta ciclico."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1e-3); l = np.log2(f)
    g = 1 / (1 + np.exp(-(l - np.log2(basso)) / dolce * 4)) / (1 + np.exp((l - np.log2(alto)) / dolce * 4))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))
def rumore(s, basso, alto):
    x = banda(R.standard_normal(int(s * SR)), basso, alto); return x / np.abs(x).max()
def modi(s, voci):
    """Un oggetto colpito: ogni voce è (frequenza, quanto dura, quanto è forte)."""
    t = T(s); return coda(sum(a * np.sin(2 * np.pi * f * t + R.uniform(0, .6)) * np.exp(-t / d) for f, d, a in voci), s * .35)
def attacco(x, s=0.002):
    n = int(s * SR); x = x.copy(); x[:n] *= np.linspace(0, 1, n); return x
def coda(x, s=0.02):
    n = int(s * SR); x = x.copy(); x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2; return x
def stanza(x, dura=0.35, quanto=0.12, cupo=4500):
    """Un po' di eco della veranda."""
    r = rumore(dura * 2, 200, cupo) * np.exp(-T(dura * 2) / (dura / 3)); r /= np.sqrt((r ** 2).sum())
    n = len(x) + len(r); y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(r, n), n); y[:len(x)] = y[:len(x)] * quanto + x; y[len(x):] *= quanto; return y
def scivola(da, a, s, curva=1.0):
    """Fase di una nota che passa da una frequenza all'altra."""
    f = da + (a - da) * np.linspace(0, 1, int(s * SR)) ** curva; return 2 * np.pi * np.cumsum(f) / SR

def legno(alto=1.0, dura=1.0, s=0.3): return modi(s, [(190 * alto, .045 * dura, 1), (330 * alto, .035 * dura, .7), (560 * alto, .022 * dura, .5), (910 * alto, .014 * dura, .3)])
def vetro(f=2300, s=0.9): return attacco(modi(s, [(f, .28, 1), (f * 1.006, .25, .6), (f * 2.32, .16, .5), (f * 4.25, .08, .3), (f * 6.63, .04, .15)]), .0008)
def moneta(f=3300, s=0.5): return attacco(modi(s, [(f, .10, 1), (f * 1.013, .09, .8), (f * 1.58, .07, .7), (f * 2.24, .05, .5), (f * 2.91, .03, .3)]), .0005)
def marimba(f, s=0.7): return attacco(modi(s, [(f, .20, 1), (f * 3.98, .05, .28), (f * 9.2, .015, .08)]) + metti(vuoto(s), rumore(.01, 800, 4000) * np.exp(-T(.01) / .003), 0, .12), .001)
def foglio(s=0.12, basso=1800, alto=9000):
    t = T(s); return rumore(s, basso, alto) * np.sin(np.pi * (t / s) ** .6) ** 1.6 * (1 + .5 * rumore(s, 20, 90))
def ottone(f, s, forza=1.0, wah=0.0):
    """Trombone finto: le armoniche si aprono con il fiato."""
    t = T(s); fiato = np.minimum(1, t / .05) * np.minimum(1, (s - t) / .07); ap = fiato * (1 - wah * .6 * (1 - np.sin(np.pi * np.minimum(1, t / s))))
    ph = 2 * np.pi * np.cumsum((f if np.ndim(f) else np.full(len(t), f)) * (1 + .006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / .3))) / SR
    return forza * fiato * sum(np.sin(k * ph) / k ** (.6 + 1.5 * (1 - .75 * ap)) for k in range(1, 13)) * .5
def nota(m): return 440 * 2 ** ((m - 69) / 12)

# ---------- i suoni ----------
def dado(k):
    a = [1, .93, 1.08, 1.15][k]
    x = legno(1.25 * a, .8, .22) * .55 + modi(.22, [(2350 * a, .011, .8), (3720 * a, .008, .6), (5200 * a, .005, .4)])
    return stanza(attacco(metti(x, rumore(.004, 1500, 9000), 0, .7), .0004), .18, .07)
def passo(k):
    a = [1, 1.07, .94, 1.12][k] # il fondo della pedina sul cartone, con un'ombra di vetro
    x = legno(1.45 * a, .75, .2) + metti(vuoto(.2), vetro(2900 * a, .19), .002, .05) + metti(vuoto(.2), rumore(.012, 300, 2500) * np.exp(-T(.012) / .004), 0, .4)
    return stanza(attacco(x, .001), .15, .05, 2500)
def treno():
    # sbuffi ogni 0,2 s, uno più forte ogni quattro, e le ruote sulle giunzioni; comincia dove finisce
    s = 3.2; n = int(s * SR); x = np.zeros(n); largo = rumore(s, 350, 2600); cupo = rumore(s, 90, 420); t = T(s)
    for k in range(16):
        d = (t - k * .2) % s; x += (largo * .55 + cupo * .8) * np.minimum(1, d / .012) * np.exp(-d / (.055 if k % 4 else .075)) * (1 if k % 4 == 0 else .62 if k % 2 == 0 else .5)
    x += rumore(s, 2500, 7000) * .035 + rumore(s, 60, 160) * .10
    for k in range(4):
        for q, f in [(.1, .5), (.17, .35)]:
            y = legno(2.1, .6, .12) * f * .35 + modi(.12, [(1900, .012, .12), (2750, .009, .08)]); i = (int((k * .8 + q) * SR) + np.arange(len(y))) % n; x[i] += attacco(y, .001)
    return x
def fischio():
    def tu(s):
        t = T(s); aria = np.minimum(1, t / .045) * np.minimum(1, (s - t) / .12); piega = 1 - .06 * np.exp(-t / .05) - .03 * np.maximum(0, (t - s + .12) / .12)
        x = sum(a * np.sin(2 * np.pi * np.cumsum(f * piega * (1 + .004 * np.sin(2 * np.pi * 6 * t + f))) / SR) for f, a in [(622, 1), (740, .85), (932, .7), (1244, .22), (1480, .16), (1866, .1)])
        return (x * .33 + rumore(s, 900, 5000) * .16) * aria
    x = vuoto(1.55); metti(x, tu(.26), 0, .8); metti(x, tu(.95), .38); return stanza(x, .9, .22)
def timbro():
    x = vuoto(.5); metti(x, np.sin(scivola(150, 52, .28, .35)) * np.exp(-T(.28) / .07), 0, 1.3); metti(x, legno(.85, 1.4), 0, 1.3)
    metti(x, rumore(.03, 700, 6000) * np.exp(-T(.03) / .006), 0, .7); metti(x, foglio(.07, 900, 4500), .17, .10) # si stacca dalla carta
    return stanza(attacco(np.tanh(x * 1.3), .0005), .3, .1)
def cantiere():
    x = vuoto(.95)
    for q, a, f in [(0, 1, .7), (.17, 1.04, .8), (.34, 1.1, 1)]:
        metti(x, legno(1.1 * a, 1), q, f); metti(x, attacco(modi(.25, [(2650 * a, .05, .5), (4310 * a, .03, .3), (6100 * a, .02, .15)]), .0005), q, f * .55); metti(x, rumore(.006, 1000, 8000), q, f * .4)
    metti(x, marimba(784, .4), .52, .5); metti(x, marimba(1047, .4), .60, .5); return stanza(x, .25, .1)
def nebbia():
    s = 2.3; t = T(s); su = np.sin(np.pi * np.minimum(1, t / s)) ** 1.2
    vento = sum(rumore(s, b, b * 1.7) * np.exp(-((t / s - c) / .28) ** 2) for b, c in [(260, .2), (430, .45), (330, .75)]) * .45
    corno = sum(a * np.sin(2 * np.pi * np.cumsum(f * (1 - .03 * np.exp(-t / .12))) / SR) for f, a in [(98, 1), (147, .5), (196, .5), (294, .25), (392, .12), (98.7, .6)])
    return stanza(vento * su + corno * .32 * np.minimum(1, t / .22) * np.clip((1.75 - t) / .5, 0, 1), 1.4, .35, 1800)
def carta():
    x = vuoto(.85); metti(x, foglio(.30, 1400, 6500), 0, .55); metti(x, foglio(.10, 2200, 10000), .50, .9); metti(x, legno(1.7, .5, .12), .61, .35); metti(x, rumore(.008, 1500, 9000), .61, .35) # arriva, poi si gira
    return stanza(x, .15, .06)
def incasso():
    x = vuoto(.95)
    for q, f, a in [(0, 3050, .6), (.055, 3480, .55), (.12, 3240, .7), (.17, 3900, .6), (.25, 3620, .8), (.36, 4350, 1)]: metti(x, moneta(f), q, a * .5); metti(x, rumore(.003, 3000, 12000), q, a * .2)
    return stanza(x, .25, .1, 8000)
def pagamento():
    x = vuoto(.75)
    for k, q in enumerate([0, .085, .16, .24, .33]): metti(x, foglio(.075 + .01 * k, 1700, 8000), q, .5 + .1 * k)
    metti(x, legno(1.0, .8), .45, .5); metti(x, foglio(.06, 700, 3500), .45, .6); return stanza(x, .15, .06)
def turno(): # un cin cin e due note
    x = vuoto(1.2); metti(x, vetro(2093, 1.1), 0, .16); metti(x, marimba(784), 0, .8); metti(x, marimba(1047, .9), .14, 1); metti(x, vetro(3136, 1.0), .14, .12); return stanza(x, .4, .12)
def asta():
    x = vuoto(.8)
    for q, f in [(0, .8), (.2, 1)]: metti(x, legno(1.55, 1.5, .4), q, f); metti(x, rumore(.005, 900, 6000), q, .5 * f); metti(x, np.sin(scivola(210, 120, .1)) * np.exp(-T(.1) / .03), q, .5 * f)
    return stanza(x, .5, .16)
def offerta(): x = vuoto(.55); metti(x, legno(1.9, .7, .15), 0, .35); metti(x, vetro(1760, .5), 0, .5); return stanza(coda(x, .1), .25, .1)
def proposta():
    x = vuoto(.95)
    for q, f in [(0, 659), (.12, 784), (.27, 988)]: metti(x, marimba(f), q, .8)
    return stanza(x, .3, .1)
def affare():
    x = vuoto(1.5)
    for q, f in [(0, 523), (.09, 659), (.18, 784), (.30, 1047)]: metti(x, marimba(f, .9), q, .75)
    metti(x, vetro(2350, 1.1), .38, .32); metti(x, vetro(2790, 1.1), .392, .28); return stanza(x, .45, .14)
def bancarotta():
    x = vuoto(2.6)
    for q, m, d in [(0, 58, .36), (.42, 57, .36), (.84, 56, .36)]: metti(x, ottone(nota(m), d, 1, .8), q)
    f = nota(55) * 2 ** (-np.linspace(0, 1, int(1.2 * SR)) ** 2 * 1.5 / 12) * (1 + .018 * np.sin(2 * np.pi * 5.5 * T(1.2)) * np.minimum(1, T(1.2) / .4)); metti(x, ottone(f, 1.2, 1, .5), 1.26)
    return stanza(banda(x, 90, 3800), .5, .14)
def vittoria():
    x = vuoto(3.3)
    for q, a, d in [(0, [67], .15), (.17, [67], .15), (.34, [67], .15), (.51, [72, 64], .42), (.96, [69, 65], .2), (1.18, [71, 67], .2), (1.40, [72, 67, 76, 60], 1.5)]:
        for m in a: metti(x, ottone(nota(m), d, .8 / len(a) ** .5), q)
    for k, m in enumerate([84, 88, 91, 96, 100, 103]): metti(x, marimba(nota(m), .8), 1.42 + k * .075, .22)
    metti(x, vetro(2350, 1.2), 1.95, .16); metti(x, vetro(2800, 1.2), 1.965, .14); return stanza(banda(x, 100, 9000), .7, .18)
def messaggio():
    x = vuoto(.3)
    for q, a, b in [(0, 420, 760), (.09, 560, 1050)]: metti(x, np.sin(scivola(a, b, .075, .6)) * np.sin(np.pi * T(.075) / .075) ** .7, q)
    return x
def clic(): return attacco(legno(3.2, .35, .06) + metti(vuoto(.06), rumore(.004, 1500, 7000), 0, .35), .0006)

# ---------- la musica: un valzer da sagra, con fisarmonica, mandolino e contrabbasso ----------
SOL, LAm, RE7, MIm, DO, LA7 = [55, 59, 62], [57, 60, 64], [54, 60, 62], [55, 59, 64], [55, 60, 64], [55, 61, 64]
BASSI = {id(SOL): (43, 38), id(LAm): (45, 40), id(RE7): (38, 45), id(MIm): (40, 47), id(DO): (48, 43), id(LA7): (45, 40)}
A1 = [(SOL, [(74, 1), (79, 1), (83, 1)]), (SOL, [(81, .5), (79, .5), (74, 2)]), (LAm, [(72, 1), (76, 1), (81, 1)]), (RE7, [(79, .5), (78, .5), (74, 2)]),
      (SOL, [(83, 1.5), (81, .5), (79, 1)]), (MIm, [(76, 1), (79, 1), (83, 1)]), (RE7, [(81, 1), (78, 1), (74, 1)]), (SOL, [(79, 3)])]
A2 = A1[:4] + [(DO, [(76, 1.5), (78, .5), (79, 1)]), (SOL, [(74, 1), (71, 1), (74, 1)]), (RE7, [(72, .5), (74, .5), (76, .5), (78, .5), (81, .5), (78, .5)]), (SOL, [(79, 2)])]
B = [(DO, [(76, 1), (79, 1), (84, 1)]), (DO, [(83, .5), (84, .5), (83, 1), (81, 1)]), (SOL, [(74, 1), (79, 1), (83, 1)]), (SOL, [(81, .5), (83, .5), (81, 1), (79, 1)]),
     (LA7, [(73, 1), (76, 1), (81, 1)]), (LA7, [(79, .5), (81, .5), (79, 1), (76, 1)]), (RE7, [(78, 1), (81, 1), (86, 1)]), (RE7, [(84, .5), (83, .5), (81, 1), (78, 1)])]
def ancia(m, s, stonata=.0045):
    t = T(s + .06); f = nota(m); inv = np.minimum(1, t / .035) * np.clip((s + .06 - t) / .07, 0, 1) * (1 + .10 * np.exp(-t / .12))
    return inv * sum(np.sin(2 * np.pi * f * d * k * t + k * q) / k ** 1.25 * (1 if k % 2 else .7) for d, q in [(1, 0), (1 + stonata, 1.7)] for k in range(1, min(11, int(7000 / f) + 1))) * .3
def corda(m, s=.9, pieno=1.4):
    t = T(s); f = nota(m); return attacco(coda(sum(np.sin(2 * np.pi * f * k * (1 + .0002 * k * k) * t) * np.sin(np.pi * k * .17) / k ** .8 * np.exp(-t * (2.2 + k * pieno)) for k in range(1, min(16, int(9000 / f) + 1))), .05), .001) * .7
def basso(m): t = T(.55); f = nota(m); return coda(attacco(sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * (3.5 + 2.5 * k)) for k, a in [(1, 1), (2, .7), (3, .4), (4, .2), (5, .1)]), .004), .08)
def musica():
    b = 60 / 138; brani = [(SOL, []), (RE7, []), (SOL, []), (SOL, [])], A1, A2, B, A2, A1, A2, B, A2
    battute = sum(len(p) for p in brani) + 2; canali = {k: vuoto(battute * 3 * b + 2) for k in ['fisa', 'mando', 'accordi', 'basso']}; g = 0
    for i, parte in enumerate(brani):
        for acc, mel in parte:
            q = g * 3 * b; u = 1 + .02 * R.standard_normal()
            metti(canali['basso'], basso(BASSI[id(acc)][g % 2]), q, .9 * u)
            for z in (1, 2):
                for j, m in enumerate(acc): metti(canali['accordi'], corda(m, .35, 3), q + z * b + j * .008, .34 if z == 1 else .28)
            for m, d in mel:
                dove = q + R.normal(0, .004) if q else q; sola = i in (5, 6)
                if not sola: metti(canali['fisa'], ancia(m, d * b * .93), max(0, dove), .55)
                if sola: # il mandolino tremola sulle note lunghe
                    colpi = max(1, round(d * 4)) if d >= 1.5 else 1
                    for c in range(colpi): metti(canali['mando'], corda(m, .7), dove + c * d * b / colpi, .8 * (1 if c == 0 else .55))
                elif i >= 7: metti(canali['mando'], corda(m - (3 if (m - 3) % 12 in (7, 9, 11, 0, 2, 4, 6) else 4), .6), dove, .4) # una terza sotto
                q += d * b
            if i in (5, 6): # dietro al mandolino la fisarmonica tiene l'accordo
                for m in acc: metti(canali['fisa'], ancia(m, 3 * b * .97), g * 3 * b, .09)
            g += 1
    fine = g * 3 * b
    for m in (67, 71, 74, 79): metti(canali['fisa'], ancia(m, 2.2 * b), fine, .3)
    metti(canali['basso'], basso(43), fine, 1); [metti(canali['mando'], corda(m, 1.4), fine + j * .03, .5) for j, m in enumerate((67, 71, 74, 79, 83))]
    pan = {'fisa': -.22, 'mando': .32, 'accordi': .15, 'basso': 0}
    lati = []
    for l in (-1, 1): lati.append(banda(stanza(sum(x * (1 + l * pan[k]) for k, x in canali.items()), .8, .16), 45, 7500))
    return np.stack([coda(y[:int((fine + 3) * SR)], 1.0) for y in lati])

# ---------- scrittura ----------
# nome: (come si fa, quante versioni, volume percepito in dB); poi il gioco li dosa con VOLUMI in suoni.gd
SUONI = {'dado': (dado, 4, -23), 'passo': (passo, 4, -23.5), 'treno': (treno, 0, -21.5), 'fischio': (fischio, 0, -17), 'timbro': (timbro, 0, -19), 'cantiere': (cantiere, 0, -20), 'nebbia': (nebbia, 0, -19),
         'carta': (carta, 0, -21), 'incasso': (incasso, 0, -20), 'pagamento': (pagamento, 0, -20), 'turno': (turno, 0, -17), 'asta': (asta, 0, -19), 'offerta': (offerta, 0, -18.5), 'proposta': (proposta, 0, -18),
         'affare': (affare, 0, -17), 'bancarotta': (bancarotta, 0, -18), 'vittoria': (vittoria, 0, -16), 'messaggio': (messaggio, 0, -18), 'clic': (clic, 0, -23), 'musica': (musica, 0, -26)}
def volume(x):
    """Quanto sembra forte all'orecchio (curva A): il quarto di secondo più intenso, o la media nei brani lunghi."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1) ** 2
    a = 1.26 * 12194 ** 2 * f ** 2 / ((f + 20.6 ** 2) * np.sqrt((f + 107.7 ** 2) * (f + 737.9 ** 2)) * (f + 12194 ** 2))
    y = np.fft.irfft(np.fft.rfft(x) * a, len(x)) ** 2; n = min(len(y), SR // 4); s = np.concatenate([[0], np.cumsum(y)])
    return 10 * np.log10(y.mean() if len(y) > 10 * SR else ((s[n:] - s[:-n]) / n).max())
def scrivi(nome, x, db):
    x = np.atleast_2d(x)
    for _ in range(4): # le punte si arrotondano invece di gracchiare, e poi si ricontrolla il volume
        x = x * 10 ** ((db - volume(x.mean(axis=0))) / 20); x = np.where(np.abs(x) > .6, np.sign(x) * (.6 + .36 * np.tanh((np.abs(x) - .6) / .36)), x)
    if nome != 'treno': fine = np.nonzero(np.abs(x).max(axis=0) > .002)[0][-1]; x = x[:, :fine + 1] # via il silenzio in fondo
    if nome != 'treno': x = np.stack([coda(y) for y in x]) # il treno gira in tondo: niente sfumatura
    with wave.open(os.path.join(QUI, nome + '.wav'), 'wb') as w: w.setparams((len(x), 2, SR, 0, 'NONE', '')); w.writeframes((x.T * 32767).round().astype('<i2').tobytes())
    print('%-12s %5.2f s' % (nome, x.shape[1] / SR))
for nome, (fai, versioni, db) in SUONI.items():
    if sys.argv[1:] and nome not in sys.argv[1:]: continue
    for k in range(max(1, versioni)): scrivi(nome + ('-%d' % (k + 1) if k else ''), fai(k) if versioni else fai(), db)
