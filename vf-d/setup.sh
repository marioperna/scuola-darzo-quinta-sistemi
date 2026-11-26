#!/bin/bash
# ------------------------------------------------------------
# setup.sh - Prepara l'ambiente della verifica "Comandi Linux - Fila D"
# Tema: server dell'azienda TermoSud S.r.l.
# Uso:  bash setup.sh      (NON usare sudo, NON modificare)
# Se viene rilanciato, ricrea tutto da capo.
# Durante la prova la connessione a Internet viene bloccata e ogni
# tentativo di uscire in rete viene registrato. consegna.sh la ripristina.
# ------------------------------------------------------------

BASE="$HOME/termosud"

echo "Preparazione dell'ambiente TermoSud in corso..."

# --- 0. Rete e strumenti (la rete serve ora, il blocco arriva alla fine) ---
# Se c'e' un blocco precedente (script rilanciato) lo toglie, cosi' la rete funziona.
for cmd in iptables ip6tables; do
    sudo $cmd -D OUTPUT -j TERMOSUD_BLOCK 2>/dev/null
    sudo $cmd -F TERMOSUD_BLOCK 2>/dev/null
    sudo $cmd -X TERMOSUD_BLOCK 2>/dev/null
done

# Installa subito gli strumenti che servono durante la prova, perche'
# dopo il blocco non sara' piu' possibile scaricare nulla.
echo "Installazione degli strumenti (serve qualche minuto)..."
sudo apt-get update -qq > /dev/null 2>&1
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq build-essential zip iptables > /dev/null 2>&1
if ! command -v g++ > /dev/null || ! command -v zip > /dev/null || ! command -v iptables > /dev/null; then
    echo "ATTENZIONE: installazione incompleta (g++, zip o iptables mancanti). Avvisa il docente."
fi

# --- 1. Pulizia di un eventuale ambiente precedente ----------
pkill -f sovraccarico.sh 2>/dev/null
rm -rf "$BASE"
for utente in lferrari emarchi drusso; do
    sudo deluser --remove-home "$utente" >/dev/null 2>&1
done
for gruppo in esterni fornitori tecnici lferrari emarchi drusso; do
    sudo groupdel "$gruppo" >/dev/null 2>&1
done

# --- 2. Struttura delle cartelle ------------------------------
mkdir -p "$BASE/da_smistare/vecchi"
mkdir -p "$BASE/log"
mkdir -p "$BASE/riservato"
mkdir -p "$BASE/strumenti"
mkdir -p "$BASE/condivisa/tecnico/2024/vecchi_progetti"
mkdir -p "$BASE/condivisa/cataloghi"
mkdir -p "$BASE/condivisa/foto"
mkdir -p "$BASE/condivisa/schede"

# --- 3. File da smistare --------------------------------------
echo "Rapporto di intervento n. 301 - caldaia condominio Via Roma 12 - tecnico Russo"    > "$BASE/da_smistare/intervento_301.txt"
echo "Rapporto di intervento n. 302 - pompa di calore villetta Bianchi - tecnico Marchi" > "$BASE/da_smistare/intervento_302.txt"
echo "Rapporto di intervento n. 303 - termostato ufficio Studio Verdi - tecnico Russo"   > "$BASE/da_smistare/intervento_303.txt"
echo "Offerta per la sostituzione di 8 caldaie - cliente Condominio Aurora"               > "$BASE/da_smistare/offerta_aurora.txt"
echo "Offerta per un impianto a pavimento - cliente Rinaldi S.r.l."                      > "$BASE/da_smistare/offerta_rinaldi.txt"
echo "Ricordarsi di programmare i controlli fumi entro ottobre."                         > "$BASE/da_smistare/promemoria.txt"
echo "file vecchio" > "$BASE/da_smistare/vecchi/bozza1.old"
echo "file vecchio" > "$BASE/da_smistare/vecchi/bozza2.old"
echo "file vecchio" > "$BASE/da_smistare/vecchi/listino_2022.old"

# --- 4. File nascosto -----------------------------------------
echo "Appunti lasciati da Luca Ferrari" > "$BASE/.appunti_ferrari"

# --- 5. Log degli accessi alla rete (45 righe, 5 accessi negati) ---
LOG="$BASE/log/accessi_rete.log"
: > "$LOG"
utenti=(tecnici magazzino segreteria contabilita)
ip=(192.168.30.12 192.168.30.27 192.168.30.33 192.168.30.41)
for i in $(seq 1 45); do
    min=$((470 + i * 10))
    ora=$(printf "%02d:%02d:%02d" $((min / 60)) $((min % 60)) $(((i * 23) % 60)))
    n=$((i % 4))
    case $i in
        1)  echo "2026-11-17 07:36:42 INFO Avvio del servizio di accesso alla rete" >> "$LOG" ;;
        7|13|14|26|38)
            echo "2026-11-17 $ora ERRORE Accesso NEGATO utente=ospite ip=203.0.113.120" >> "$LOG" ;;
        18|33)
            echo "2026-11-17 $ora AVVISO Temperatura della CPU elevata" >> "$LOG" ;;
        45) echo "2026-11-17 16:12:05 INFO Accesso riuscito utente=lferrari ip=192.168.30.77" >> "$LOG" ;;
        *)  echo "2026-11-17 $ora INFO Accesso riuscito utente=${utenti[$n]} ip=${ip[$n]}" >> "$LOG" ;;
    esac
done

# --- 6. File riservato e strumenti ----------------------------
echo "Contratti del personale TermoSud - documento riservato" > "$BASE/riservato/contratti.txt"
chmod 644 "$BASE/riservato/contratti.txt"

cat > "$BASE/strumenti/avvia_backup.sh" << 'EOF2'
#!/bin/bash
echo "Backup TermoSud: copia completata, nessun errore."
EOF2
chmod 644 "$BASE/strumenti/avvia_backup.sh"

# --- 7. Cartella condivisa ------------------------------------
echo "Cassaforte ufficio TermoSud  -  Codice: 7391-Sole" > "$BASE/condivisa/tecnico/2024/vecchi_progetti/codice_cassaforte.txt"
echo "Progetto impianto scuola media - bozza" > "$BASE/condivisa/tecnico/2024/progetto_scuola.txt"
echo "Scheda tecnica caldaia a condensazione" > "$BASE/condivisa/schede/caldaia.txt"
echo "Scheda tecnica pompa di calore" > "$BASE/condivisa/schede/pompa_calore.txt"
head -c 2M /dev/urandom > "$BASE/condivisa/foto/cantiere_aurora.jpg"
head -c 5M /dev/urandom > "$BASE/condivisa/cataloghi/catalogo_caldaie.pdf"

# --- 9. Utente e gruppo gia' presenti sul server --------------
sudo useradd -m -s /bin/bash -c "Luca Ferrari" lferrari
echo "lferrari:Termosud2025" | sudo chpasswd
sudo groupadd esterni
sudo usermod -aG esterni lferrari

# --- 10. Processo anomalo -------------------------------------
cat > /tmp/sovraccarico.sh << 'EOF'
#!/bin/bash
while true; do
    :
done
EOF
chmod +x /tmp/sovraccarico.sh
setsid nohup /tmp/sovraccarico.sh > /dev/null 2>&1 &

# --- 11. Registrazione dei comandi digitati -------------------
# Ogni comando viene salvato subito in ~/.bash_history, con data e ora.
# Se esiste un blocco di una versione precedente lo toglie (e' sempre in fondo al file).
# Toglie anche i blocchi lasciati dalle altre file (es. VERIFICA-ECOPRINT).
if grep -q "^# VERIFICA-[A-Z]*:" "$HOME/.bashrc" 2>/dev/null; then
    sed -i '/^# VERIFICA-[A-Z]*:/,$d' "$HOME/.bashrc"
fi
echo '# VERIFICA-TERMOSUD: salvataggio immediato dei comandi' >> "$HOME/.bashrc"
echo 'export HISTFILE="$HOME/.bash_history"' >> "$HOME/.bashrc"
echo 'shopt -s histappend' >> "$HOME/.bashrc"
echo 'HISTSIZE=5000' >> "$HOME/.bashrc"
echo 'HISTFILESIZE=5000' >> "$HOME/.bashrc"
echo 'HISTCONTROL=' >> "$HOME/.bashrc"
echo 'HISTTIMEFORMAT="%H:%M:%S  "' >> "$HOME/.bashrc"
echo 'PROMPT_COMMAND="history -a${PROMPT_COMMAND:+; $PROMPT_COMMAND}"' >> "$HOME/.bashrc"
: > "$HOME/.bash_history"
date "+%Y-%m-%d %H:%M:%S" > "$BASE/.inizio_prova"

# --- 12. Blocco della rete ----------------------------------------
# Tutto il traffico in uscita viene respinto, tranne quello locale (lo).
# L'interfaccia resta configurata, quindi "ip addr" mostra ancora l'indirizzo.
# Prima di respingere, ogni pacchetto viene scritto nel log del kernel
# (prefisso TERMOSUD-BLOCCO), con un massimo di 20 righe al minuto.
for cmd in iptables ip6tables; do
    command -v $cmd > /dev/null || continue
    sudo $cmd -N TERMOSUD_BLOCK
    sudo $cmd -A TERMOSUD_BLOCK -o lo -j RETURN
    sudo $cmd -A TERMOSUD_BLOCK -m limit --limit 20/min --limit-burst 20 -j LOG --log-prefix "TERMOSUD-BLOCCO " 2>/dev/null
    sudo $cmd -A TERMOSUD_BLOCK -j REJECT
    sudo $cmd -I OUTPUT 1 -j TERMOSUD_BLOCK
done
if sudo iptables -C OUTPUT -j TERMOSUD_BLOCK 2>/dev/null; then
    BLOCCO="Internet BLOCCATO"
else
    BLOCCO="ATTENZIONE: blocco di rete NON attivo, avvisa il docente"
fi

# --- 13. Apertura automatica del nuovo terminale -------------------
# Il nuovo terminale legge il .bashrc appena modificato, quindi registra i comandi.
# Parte staccato da questo script: resta aperto anche se si chiude il vecchio.
AVVIO='clear; echo "============================================================"; echo " Terminale della verifica pronto."; echo " Da qui in poi i comandi vengono registrati."; echo " Puoi chiudere il terminale precedente."; echo "============================================================"; echo; cd ~; exec bash -i'
APERTO=0
if [ -n "$DISPLAY$WAYLAND_DISPLAY" ]; then
    for t in gnome-terminal ptyxis xterm x-terminal-emulator; do
        command -v $t > /dev/null || continue
        case $t in
            gnome-terminal|ptyxis) setsid nohup $t -- bash -c "$AVVIO" > /dev/null 2>&1 & ;;
            *)                     setsid nohup $t -e bash -c "$AVVIO" > /dev/null 2>&1 & ;;
        esac
        APERTO=1
        break
    done
fi

echo ""
echo "============================================================"
echo " Ambiente pronto.  ($BLOCCO)"
if [ $APERTO -eq 1 ]; then
    echo " Si sta aprendo un NUOVO TERMINALE: usa quello per la prova."
    echo " Puoi chiudere questo."
else
    echo " ORA CHIUDI QUESTO TERMINALE E APRINE UNO NUOVO (Ctrl+Alt+T)."
fi
echo " I comandi digitati in QUESTO terminale non vengono registrati."
echo "============================================================"
