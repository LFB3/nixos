# Direkter Betrieb ohne vorgeschalteten Schutzdienst

Java, Bedrock und die **Öffentlichen Seiten** teilen sich die eine Adresse `mc.lucafb.net`. Dafür ist der Name ein A-Record ohne Cloudflare-Proxy, die Website wird direkt von der VM über Caddy ausgeliefert, und das **Admin-Panel** ist allein durch Passkeys geschützt (kein Cloudflare Access, kein Tunnel für diese Adresse).

## Considered Options

- **Website über den Cloudflare Tunnel:** eine Tunnel-Route ist eine proxied CNAME und kann auf demselben Namen nicht neben dem A-Record für Java/Bedrock stehen. Verworfen, weil die eine Adresse wichtiger ist.
- **Java über TCPShield, Website über Cloudflare, Bedrock anderswo:** der kostenlose TCPShield-Plan deckt nur Java ab (Bedrock ist Premium), und ein Name kann nicht gleichzeitig TCPShield-CNAME, Cloudflare-Proxy und direkter Bedrock-A-Record sein. Die VM-IP bliebe wegen Bedrock ohnehin öffentlich. Verworfen für den Start.
- **Cloudflare Access vor `/admin*`:** bietet keine eigenen Passkeys und wäre ohne Tunnel nicht ohne Umbau vorschaltbar.

## Consequences

Es gibt keinen vorgeschalteten DDoS-Filter, die Sicherheit des **Admin-Panels** hängt allein an der Passkey-Umsetzung (Rate-Limit, Rechtetrennung, getrennte Prozesse für öffentlichen und Admin-Teil). Der Proxy wird so gebaut, dass sich TCPShield später nur für Java nachrüsten lässt (Proxy-Protokoll per Schalter, Java-Zugang über SRV-Eintrag).
