# Izmaiņu apraksts

## v1.2.0

* Papildinājumi
  * 238523 - EudiWalletKit SDK atjaunošana uz 10.5
  * 243523 - Maksājuma uzdevuma izveide
  
* Labojumi
  * 242179 - Nevar parakstīt datni
  * 243063 - Nepilnīga dokumenta kartīte, pievienojot maksāšanas veidu no issuer
  * 243077 - Pieejamo dokumentu sarakstā dublē "Maksāšanas veids"
  * 243218 - Kļūda, maksājot, ja labo merchant nosaukumu

## v0.1.8

* Papildinājumi
  * 239167 - SEB uzrādīšana dokumentu sarakstā

## v0.1.7

* Papildinājumi
  * 232262 -  iOS ierīces PIN izmantošana
  * 237849 -  Pieprasītāja nosaukums transakcijas vēsturē

* Labojumi
  * 237726 - Nevar izdzēst maku, ja ierīcē nav face-id
  * 237728 - Ja nav zīmoga, tad pievienojot attēlo, ka veiksmīgi pievienots dokuments

## v0.1.6

* Papildinājumi
  * 236724 - Lietotnes PIN aizstāšana ar sistēmas biometriju vai PIN

* Labojumi
  * 236676 - Grāda attēlošana uz izglītības dokumenta kartiņas
  * 236750 - Izmantošanas vēsturē neattēlo nosaukumu, parakstot eparaksts mobile app
  * 235139 - Neizvada atbilstošu kļudas paziņojumu, ja datnes formāts nav derīgs
  * 233709 - PDF datne netiek parakstīta

## v0.1.5

* Papildinājumi
  * 233840 - Pieejamo dokumentu sarakstā pievienot PID attēlošanu
  * 231758 - Parakstīšanas ieviešana
  * 234672 - Pievienot failu atvēršanu no direktorijas, lai parakstītu

* Labojumi
  * 233673 - Pievienojot eParakstu, tiek pievienots eZīmogs
  * 233818 - Pievienojot PID, pievienojas arī eParaksts un eZīmogs
  * 233824 - Lejupielādēt un Dalīties pogas dara vienu un to pašu
  * 234305 - Izvada lejupielādes paziņojumu, pirms fails ir lejupielādēts
  * 234358 - Zīmogojot datni, izvada skatu par parakstīšanu
  * 234390 - Pēc parakstīšanas un ezīmogošanas attēlo izvēles skatu
  * 234578 - Atverot APP attēlojas filtrs "Neaktīvie dokumenti"
  * 234588 - Izvada kļūdu, zīmogojot PDF datni
  * 235139 - Neizvada atbilstošu kļudas paziņojumu, ja datnes formāts nav derīgs
  * 234790 - Ja atceļ datnes pievienošanu, nevar iziet no lapas

## v0.1.4

* Papildinājumi
  * 231306 - Tumšā tēma
  * 230359 - Drošības pārbaudes paziņojuma attēlošana, ja ierīcē nav iestatīts PIN

* Labojumi
  * 231393 - Obligāto lauku attēlošana un apstrāde
  * 231856 - Izvada nezināmu kļūdu, ja atceļ ierīces autentifikāciju pievienojot dokumentu
  * 231829 - Pazuduši pogu tulkojumi, dzēšot dokumentu
  * 230536 - E-pasta ievades laukam trūkst validācijas
  * 230519 - Palielinās APP skats, ja ekrānā veic "dubultklikšķi"
  * 230349 - Maku var deaktivizēt bez papildu apstiprinājuma
  * 230094 - Nebeidzams cikls, ja mēģina pievienot dokumentu, kurš nav pieejams
  * 229874 - Dokumenta pievienošanas atcelšana nav iespējama, ja ir atvērts eParaksts mobile
  * 227840 - Var pievienot vienu dokumentu vairākas reizes
  * 230699 - Paziņojums par neveiksmīgu PIN ievadi

## v0.1.3

* Papildinājumi
  * 230346 - Nodrošināti 3 mēģinājumi verifikācijas koda ievadei
  * 228975 - vienota QR skenēšana (skenē gan dokumentu gan verifikāciju)
  * 226806 - Nofiltrēt, ka netiek rādīts divas reizes vadītāja apliecības un digitālās identitātes
  * 229787 - Izmantošanas vēstures attēlošanas secība
  * 230719 - Pielikt paziņojuma izvadīšanu par maka izdzēšanu

* Labojumi
  * 227957 - Pievienojot vai dzēšot biometriju, nenotiek lapas pārlāde
  * 228025 - Uzrādot MDL dokumentu, pirms nodošanas attēlot kategorijas nevis visu datu masīvu
  * 228546 - Nolasot QR no portāla, netiek validēts ievadītais apstiprinājuma kods
  * 229556 - Pievienojot dokumentus, tiem jābūt uzreiz favorītos
  * 229558 - nevar pievienot dokumentu favorītiem, izvada kļūdu
  * 229756 - iespējams pietuvināt un attālināt ekrāna attēlojumu
  * 229786 - Diplomam nav pielikta LV lokalizācija
  * 229880 - pēc maka dzēšanas ir pieejama transakciju vēsture
  * 230110 - netulkots paziņojums, ja ievada nekorektu verifikācijas kodu
  * 230348 - Face-ID pievienošana, ja telefonā nav Face-ID - ir poga, bet nekas nenotiek
  * 230517 - Ievadot verifikācijas kodu, nodzēš 0
  * 230530 - Neizvada kļūdu, ja PIN izveidē atkārtotais PIN nesakrīt
  * 230550 - Ja dokumenti izsniegti latviski, tad neattēlojas datumi uz kartītes
  * 230557 - Ja 3x nepareizi ievada e-pastā saņemto verifikācijas kodu, tad atgriežas uz tālruņa nr, ievadi

## v0.1.2

* Papildinājumi
  * 228581 Transakcijas
  * 228628 Kartīšu teksti

* Labojumi
  * 228025 - MDL kategoriju attēlošanas sakārtošana pie verifikācijas
  * 228546 - tx_code validācija
  * 227957 - Iestatīju pārlādēšana pie biometrijas maiņas gadījuma
  * 227776 - Atkārtota QR koda apstrādes pilnveidošana
  * 226806 - Onboardings - pieejamo apliecinājumu izvēlnes sakārtošana (nerādīt dubultā).
  * 229756 - Iespējams pietuvināt un attālināt ekrāna attēlojumu
  * 229556 - Pievienojot dokumentus, tiem jābūt uzreiz favorītos
  
## v0.1.0

Sākotnējā piegāde
