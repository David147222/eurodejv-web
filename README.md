# Web eurodejv.cz

Nový web stavební firmy EuroDejv. Statický web bez databáze: texty a ceny jsou v souborech JSON,
`build.js` z nich sestaví hotové stránky do složky `dist/`.

Web má dvě půlky: **Stavíme** (stavební práce, zateplení, zemní práce, drcení a štěrk) a **Půjčovna**
(katalog strojů a nářadí, lešení). V půjčovně jde u každé věci kliknout na „Přidat do poptávky“
a vybrané věci se samy doplní do poptávkového formuláře.

## Kde co je

| Soubor | Co v něm je |
| --- | --- |
| `content/stranky/*.json` | stránky (nadpis, popis pro Google, obsah v HTML) |
| `content/pujcovna.json` | katalog půjčovny: kategorie, stroje, parametry, ceny |
| `content/ceniky.json` | ceníky služeb (zemní práce, zateplení, drcení, lešení, materiál) |
| `content/reference.json` | reference (skupiny fotek) |
| `content/eu.json` | projekty spolufinancované EU |
| `content/fotky.json` | fotky použité v textech a jejich popisky |
| `content/nastaveni.json` | kontakty, obchodní údaje firem, certifikáty, weby skupiny |
| `src/struktura.json` | menu, podmenu obou půlek webu, patička |
| `src/seo.json` | údaje pro vyhledávače |
| `src/style.css`, `src/site.js` | vzhled a skripty |
| `src/poptavka.php` | odeslání poptávky e-mailem na adresu z nastavení |
| `admin/` | administrace (Decap CMS) na adrese /admin/ |
| `public/` | fotky, dokumenty, písma, logo, `.htaccess` pro Wedos |

V obsahu stránek se vkládají bloky značkami: `{{cenik:klic}}`, `{{pujcovna}}`, `{{pujcovna:klic}}`,
`{{reference}}`, `{{reference-vyber}}`, `{{eu}}`, `{{firmy}}`, `{{certifikaty}}`, `{{formular}}` nebo
`{{formular:Téma}}`, `{{foto:kod}}`, `{{tel}}`, `{{telefon}}`, `{{email}}`.
`{{oblast}}` vloží seznam obcí, kde působíme (`src/seo.json` → `oblast`, totéž dostane Google jako `areaServed`).
`{{dotazy}}` vloží časté dotazy stránky z pole `dotazy` v jejím JSONu (v administraci „Časté dotazy“); Google je dostane
i jako strukturovaná data FAQPage. Odpovědi smí obsahovat odkaz a jen fakta, která jsou jinde na webu nebo je potvrdil David.

## Sestavení a kontrola

```
node build.js                                   # ostrý web do dist/
ZKUSEBNI=1 BASE=/eurodejv-web node build.js     # zkušební verze pro GitHub Pages
php -S 127.0.0.1:8090 -t dist                   # prohlédnutí v prohlížeči
```

## Zveřejnění

- **Zkušební web:** po každé změně v `main` se sám zveřejní na https://david147222.github.io/eurodejv-web/
  (skrytý před vyhledávači, formulář nic neodesílá). Workflow `zkusebni-web.yml`.
- **Wedos (eurodejv.cz):** workflow `nahrat-na-wedos.yml` po každé změně v `main` nahraje web přes SFTP na hosting eurodejv.cz.
  Přepnutí schválil David 12. 11. 2026. Starý WordPress ve složce zůstává jako záloha (nový `index.html` a `.htaccess` mají přednost).
  Údaje (SFTP, OAuth pro administraci) jsou jen v GitHub Secrets.
- WEDOS 22. 12. 2026 přesunul web na novou platformu VEDOS.hosting (administrace https://client.vedos.hosting). Staré FTP údaje
  (`FTP_*`) vedou na původní server a na webu se neprojeví, nepoužívají se.
- Nahrává skript `.github/nahrat-sftp.sh`: pošle jen změněné soubory a smaže jen ty, které sám dřív nahrál
  (seznam `.nahrane-soubory.txt` ve složce webu). Klíč serveru je v `.github/sftp-known-hosts`; když ho WEDOS změní, nahrávání
  se zastaví a heslo se neodešle.
- Na konci běhu se ověří `https://eurodejv.cz/verze.txt`. Když na živém webu není nová verze, běh skončí chybou.
- Zkouška připojení beze změn: Actions → Nahrát web na Wedos → Run workflow → `kontrola`.

## Ceny kameniva

Ceny v ceníku „Štěrk, písek a zemina“ (`content/ceniky.json` → `material-kamenivo`) = ceník lomu Pavlice
(Madest s.r.o., https://www.madest.cz/cenik, ceny bez DPH, platnost od 1. 2. 2026) + 20 %, zaokrouhleno na celé koruny
(David 12. 11. 2026). Písek 0/4 podle „0/4 Oblekovický písek“. Čistá tříděná zemina 0/8 se tím neřídí.
Když lom změní ceník, přepočítat znovu.

## Google Search Console

Web je v Search Console pod Davidovým účtem ověřený souborem `public/google09c1aac17370fa1c.html`
(obsah `google-site-verification: google09c1aac17370fa1c.html`). Starý WordPress ho uměl sám, nový web ho musí mít v repozitáři,
jinak by Google po čase ověření zrušil. **Soubor nikdy nemazat ani nepřejmenovat.**
Mapa webu `https://eurodejv.cz/sitemap.xml` se v Search Console přidává v části Soubory Sitemap.

Starý WordPress na hostingu dál leží jako záloha, ale `.htaccess` jeho soubory (`index.php`, `wp-*.php`, `xmlrpc.php`, `readme.html`,
`license.txt`) přesměrovává na úvod, aby se nespouštěly (do 19. 11. 2026 přes `/index.php?p=1` ukazoval staré stránky).

## Google značka a cookies

Starý web měl Google značku `AW-17658110042` (Google Ads, přes plugin Site Kit). David 12. 11. 2026 rozhodl, že se na nový web
nepřenáší: nový web nic neměří a lištu se souhlasem nepotřebuje. Pro případ, že by se měření jednou vracelo, je připravené
pole `google_znacka` v `content/nastaveni.json` (v administraci „Google značka – kód“). Po vyplnění se značka načte jen na ostrém webu
a jen tomu, kdo v liště klikne „Souhlasím“ (odeslaná poptávka = `generate_lead`, kliknutí na telefon = `contact`).
Pak je potřeba přepsat i odstavec Cookies na stránce `cookies` a vložit tam tlačítko `<button type="button" class="btn gh cookies-zmenit">Změnit souhlas s cookies</button>`.

## Přepnutí domény eurodejv.cz na nový web (až s Davidovým souhlasem)

Doména i DNS jsou u WEDOSu, starý web běží na webhostingu WEDOS za ochranou WEDOS Global.

1. **Záloha starého webu** (David nebo Claude přes FTP): celý starý WordPress přesunout do složky `_stary-web`
   (`.htaccess` ji zvenku zablokuje) a v administraci WEDOSu stáhnout zálohu databáze.
2. **Údaje do GitHub Secrets** (David, Settings → Secrets and variables → Actions): `SFTP_SERVER`, `SFTP_USERNAME`,
   `SFTP_PASSWORD`, `SFTP_DIR` (složka webu eurodejv.cz na hostingu WEDOS), případně `SFTP_PORT`.
3. **Přihlášení do administrace** (David): na GitHubu založit OAuth aplikaci (Settings → Developer settings → OAuth Apps,
   adresa `https://eurodejv.cz`, callback `https://eurodejv.cz/admin/auth.php`) a její Client ID a Secret uložit
   jako `OAUTH_CLIENT_ID` a `OAUTH_CLIENT_SECRET`.
4. **Pošta z formuláře** (David, WEDOS → DNS domény eurodejv.cz): TXT záznam SPF na prázdném názvu změnit na
   `v=spf1 include:_spf.previo.app include:_spf.google.com include:_spf.we.wedos.net ~all`
   (přidává se jen `include:_spf.we.wedos.net`, zbytek zůstává). Ověřit, že adresa `info@eurodejv.cz` v Google Workspace existuje.
5. **Nahrání** (Claude): Actions → Nahrát web na Wedos → Run workflow; pak v `nahrat-na-wedos.yml` zapnout nahrávání po každé změně v `main`.
6. **WEDOS Global**: vymazat mezipaměť (cache), ať se neukazuje starý web.
7. **Kontrola** (Claude + David): projít stránky a staré adresy (přesměrování), poslat zkušební poptávku
   a ověřit, že dorazila do schránky a ne do spamu, přihlásit se do `/admin/`.
8. **Google a Seznam**: v Google Search Console a v Seznam Webmaster přidat web (ověření kódem do polí v administraci
   „Kontakty a nastavení“, nebo TXT záznamem v DNS u WEDOSu), odeslat `https://eurodejv.cz/sitemap.xml` a požádat o odstranění
   starých adres, které v indexu zůstaly (`/kosik`, `/eshop`, `/author/admin`, `/index/dotace_v2/` …). Přesměrování v `.htaccess`
   pokrývají všechny staré adresy, které Google a Seznam 12. 11. 2026 znaly (ověřeno na Apache).
