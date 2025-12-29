#!/bin/bash
set -x # Hata ayıklama modu açık

# --- AYARLAR ---
WALLET="ZEPHYR2TBwvbmFP2MY3pryctzUs68jPieU18FyZQvXkvDdzeJdxtoty7Bkqa1JPcgWd6mejpmV6MeRWB26NQZYB6cjUSVvH8kyo2B"
POOL="de.zephyr.herominers.com:1111"   # düşük zorluk portu, daha stabil bağlantı için

echo "### SİSTEM HAZIRLANIYOR... ###"

# 1. Paket Kurulumu
apt-get update
apt-get install -y wget tar curl cpulimit openssl

# 2. Huge Pages
sysctl -w vm.nr_hugepages=128

# 3. XMRig İndir
if [ ! -f "./xmrig" ]; then
    echo "⬇️ XMRig İndiriliyor..."
    wget -q https://github.com/xmrig/xmrig/releases/download/v6.22.2/xmrig-6.22.2-linux-static-x64.tar.gz
    tar -xf xmrig-6.22.2-linux-static-x64.tar.gz
    mv xmrig-6.22.2/xmrig .
    rm -rf xmrig-6.22.2*
    chmod +x xmrig
fi

# 4. Rastgele Worker ID
RAND_ID=$(openssl rand -hex 4)
MY_MINER_NAME="WORKER_${RAND_ID}"

# 5. Log Dosyası
touch miner.log
chmod 666 miner.log

echo "🚀 Madenci Başlatılıyor: $MY_MINER_NAME"

# 6. Başlat
nohup ./xmrig -o $POOL -u $WALLET -p $MY_MINER_NAME -a rx/zephyr --coin zephyr --donate-level 1 --log-file=miner.log > /dev/null 2>&1 &
MINER_PID=$!

echo "✅ PID: $MINER_PID. Madenci çalıştı."
sleep 15

# 7. İzleme Döngüsü (5 saat 40 dakika)
START_LOOP=$SECONDS
while [ $((SECONDS - START_LOOP)) -lt 20400 ]; do
    
    # Madenci çalışıyor mu?
    if ! ps -p $MINER_PID > /dev/null; then
        echo "⚠️ Madenci Durdu! Yeniden başlatılıyor..."
        nohup ./xmrig -o $POOL -u $WALLET -p $MY_MINER_NAME -a rx/zephyr --coin zephyr --donate-level 1 --log-file=miner.log > /dev/null 2>&1 &
        MINER_PID=$!
    fi
    
    # CPU limiti
    cpulimit -p $MINER_PID -l 140 & > /dev/null 2>&1

    # Log snapshot
    echo "--- LOG SNAPSHOT ($MY_MINER_NAME) ---"
    tail -n 5 miner.log

    sleep 60
done

# Kapanış
kill $MINER_PID
exit 0
