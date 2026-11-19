#!/bin/bash
# ------------------------------------------------------------
# setup.sh - Prepara l'ambiente della verifica "Comandi Linux - Fila B"
# Tema: server dell'azienda EcoPrint S.r.l.
# Uso:  bash setup.sh      (NON usare sudo, NON modificare)
# Se viene rilanciato, ricrea tutto da capo.
# Durante la prova la connessione a Internet viene bloccata e ogni
# tentativo di uscire in rete viene registrato. consegna.sh la ripristina.
# ------------------------------------------------------------

BASE="$HOME/ecoprint"

echo "Preparazione dell'ambiente EcoPrint in corso..."

# --- 0. Rete e strumenti (la rete serve ora, il blocco arriva alla fine) ---
# Se c'e' un blocco precedente (script rilanciato) lo toglie, cosi' la rete funziona.
for cmd in iptables ip6tables; do
    sudo $cmd -D OUTPUT -j ECOPRINT_BLOCK 2>/dev/null
    sudo $cmd -F ECOPRINT_BLOCK 2>/dev/null
    sudo $cmd -X ECOPRINT_BLOCK 2>/dev/null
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
pkill -f rallentatore.sh 2>/dev/null
rm -rf "$BASE"
for utente in pneri sconti agallo; do
    sudo deluser --remove-home "$utente" >/dev/null 2>&1
done
for gruppo in collaboratori consulenti ufficio pneri sconti agallo; do
    sudo groupdel "$gruppo" >/dev/null 2>&1
done

# --- 2. Struttura delle cartelle ------------------------------
mkdir -p "$BASE/da_ordinare/cache"
mkdir -p "$BASE/log"
mkdir -p "$BASE/riservato"
mkdir -p "$BASE/strumenti"
mkdir -p "$BASE/condivisa/amministrazione/2023/archiviati"
mkdir -p "$BASE/condivisa/video"
mkdir -p "$BASE/condivisa/manuali"

# --- 3. File da riordinare ------------------------------------
echo "Ordine n. 201 - gennaio - fornitore Carta Nord S.p.A. - 2300 euro"   > "$BASE/da_ordinare/ordine_gennaio.txt"
echo "Ordine n. 202 - febbraio - fornitore Inchiostri Sud S.r.l. - 960 euro" > "$BASE/da_ordinare/ordine_febbraio.txt"
echo "Ordine n. 203 - marzo - fornitore Toner Italia S.n.c. - 540 euro"    > "$BASE/da_ordinare/ordine_marzo.txt"
echo "Preventivo per la fornitura di risme di carta - cliente Rossi S.p.A." > "$BASE/da_ordinare/preventivo_rossi.txt"
echo "Preventivo per la stampa di cataloghi - cliente Bruni S.r.l."        > "$BASE/da_ordinare/preventivo_bruni.txt"
echo "Ricordarsi di controllare le scorte di toner ogni lunedi."           > "$BASE/da_ordinare/appunti.txt"
echo "file temporaneo" > "$BASE/da_ordinare/cache/dati1.tmp"
echo "file temporaneo" > "$BASE/da_ordinare/cache/dati2.tmp"
echo "file temporaneo" > "$BASE/da_ordinare/cache/vecchia_stampa.tmp"

# --- 4. File nascosto -----------------------------------------
echo "File lasciato dal vecchio amministratore" > "$BASE/.vecchio_admin"

# --- 5. Log delle connessioni (40 righe, 6 connessioni rifiutate) ---
LOG="$BASE/log/connessioni.log"
: > "$LOG"
utenti=(acquisti logistica direzione produzione)
ip=(192.168.20.11 192.168.20.25 192.168.20.38 192.168.20.46)
for i in $(seq 1 40); do
    min=$((480 + i * 11))
    ora=$(printf "%02d:%02d:%02d" $((min / 60)) $((min % 60)) $(((i * 17) % 60)))
    n=$((i % 4))
    case $i in
        1)  echo "2026-11-10 07:41:09 INFO Avvio del servizio di connessione" >> "$LOG" ;;
        6|11|12|19|20|31)
            echo "2026-11-10 $ora ERRORE Connessione RIFIUTATO utente=admin ip=198.51.100.77" >> "$LOG" ;;
        14|27)
            echo "2026-11-10 $ora AVVISO Memoria quasi esaurita" >> "$LOG" ;;
        40) echo "2026-11-10 15:52:18 INFO Connessione riuscita utente=pneri ip=192.168.20.88" >> "$LOG" ;;
        *)  echo "2026-11-10 $ora INFO Connessione riuscita utente=${utenti[$n]} ip=${ip[$n]}" >> "$LOG" ;;
    esac
done

# --- 6. File riservato e strumenti ----------------------------
echo "Paghe EcoPrint - documento riservato all'amministrazione" > "$BASE/riservato/paghe.txt"
chmod 666 "$BASE/riservato/paghe.txt"

cat > "$BASE/strumenti/salva_dati.sh" << 'EOF2'
#!/bin/bash
echo "Salvataggio EcoPrint: controllo completato, nessun errore."
EOF2
chmod 644 "$BASE/strumenti/salva_dati.sh"

cat > "$BASE/strumenti/magazzino.cpp" << 'EOF2'
#include <iostream>
using namespace std;

int main() {
    cout << "Magazzino EcoPrint" << endl;
    cout << "Risme di carta: 500" << endl;
    cout << "Cartucce di toner: 40" << endl;
    return 0;
}
EOF2

# --- 7. Cartella condivisa ------------------------------------
echo "Allarme uffici EcoPrint  -  PIN: 4827-Luna" > "$BASE/condivisa/amministrazione/2023/archiviati/pin_allarme.txt"
echo "Bilancio 2023 - bozza" > "$BASE/condivisa/amministrazione/2023/bilancio.txt"
echo "Manuale del plotter" > "$BASE/condivisa/manuali/plotter.txt"
echo "Manuale dell'etichettatrice" > "$BASE/condivisa/manuali/etichettatrice.txt"
head -c 4M /dev/urandom > "$BASE/condivisa/video/spot_aziendale.mp4"

# --- 9. Utente e gruppo gia' presenti sul server --------------
sudo useradd -m -s /bin/bash -c "Paolo Neri" pneri
echo "pneri:Ecoprint2025" | sudo chpasswd
sudo groupadd collaboratori
sudo usermod -aG collaboratori pneri

# --- 10. Processo anomalo -------------------------------------
cat > /tmp/rallentatore.sh << 'EOF'
#!/bin/bash
while true; do
    :
done
EOF
chmod +x /tmp/rallentatore.sh
setsid nohup /tmp/rallentatore.sh > /dev/null 2>&1 &

# --- 11. Registrazione dei comandi digitati -------------------
# Ogni comando viene salvato subito in ~/.bash_history, con data e ora.
# Se esiste un blocco di una versione precedente lo toglie (e' sempre in fondo al file).
if grep -q "VERIFICA-ECOPRINT" "$HOME/.bashrc" 2>/dev/null; then
    sed -i '/VERIFICA-ECOPRINT/,$d' "$HOME/.bashrc"
fi
echo '# VERIFICA-ECOPRINT: salvataggio immediato dei comandi' >> "$HOME/.bashrc"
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
# (prefisso ECOPRINT-BLOCCO), con un massimo di 20 righe al minuto.
for cmd in iptables ip6tables; do
    command -v $cmd > /dev/null || continue
    sudo $cmd -N ECOPRINT_BLOCK
    sudo $cmd -A ECOPRINT_BLOCK -o lo -j RETURN
    sudo $cmd -A ECOPRINT_BLOCK -m limit --limit 20/min --limit-burst 20 -j LOG --log-prefix "ECOPRINT-BLOCCO " 2>/dev/null
    sudo $cmd -A ECOPRINT_BLOCK -j REJECT
    sudo $cmd -I OUTPUT 1 -j ECOPRINT_BLOCK
done
if sudo iptables -C OUTPUT -j ECOPRINT_BLOCK 2>/dev/null; then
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
