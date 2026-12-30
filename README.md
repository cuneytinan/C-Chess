# C-Chess

*[Türkçe ↓](#türkçe)*

**Chess with the full rules of movement in golfed C: every legal move and no other in 598 bytes, with mate and stalemate in 772, with the draw rules in 991.**

| Version | Rules | C | Python | JavaScript, terminal | Rust |
|---|---|---|---|---|---|
| **Lowest** | all moves, castling with all its conditions, en passant, promotion to any piece; refuses everything else | **598 B** `lowest.c` | – | – | – |
| **L1** | Lowest + check, mate and stalemate shown, the game ends | **772 B** `l1.c` | 974 B | 1191 B | 1782 B |
| **L2** (noblocked) | L1 + threefold repetition, 50-move rule, insufficient material | **991 B** `l2.c` | 1213 B | 1438 B | 2201 B |

Whole programs, measured with `wc -c`: they read the moves, draw the board and, in L1 and L2, end the game. L1 and L2 print the same screen, byte for byte, as [Python-Chess](https://github.com/cuneytinan/Python-Chess), [Rust-Chess](https://github.com/cuneytinan/Rust-Chess) and the JavaScript programs in `test/ref/`, which are terminal builds of [FideLite](https://github.com/cuneytinan/FideLite): L1 unchanged, L2 without its blocked-position detector and ending at the third repetition (`3R`) and after 50 moves (`50`) instead of `5R` and `75`. FIDE lets a player claim these two draws; there are no claims here, so the program ends the game itself.

**They are arbiters, not opponents.** Two people play, the program enforces the rules. There is no computer player in them.

## Quick start

```
gcc -std=gnu89 l1.c -o l1
./l1
```

or `clang -std=gnu89 l1.c -o l1`. **The flag `-std=gnu89` is required:** the code uses functions and variables without types, which newer C standards removed. Warnings are expected. No headers, no other flags, only functions of the C standard library.

Type `e2e4` and press Enter. Promotion: `e7e8n` (`r`, `b`, `n`; anything else is a queen). An illegal or unreadable line is ignored. Ctrl-D ends the program.

| | L1, L2 | Lowest |
|---|---|---|
| Board | cleared and redrawn, from the side of the player to move | 8 plain lines after every line typed, White at the bottom; nothing before the first one |
| Messages | `C!` check, `W#` `B#` mate, `SM` stalemate; L2 also `IM` insufficient material, `3R` threefold repetition, `50` 50 moves, and the counters `M=` `R=` | none; after mate it just refuses every move |
| Input | upper or lower case, the move starts the line | lower case only, spaces and empty lines before the move are skipped |

## Next to the smallest C chess programs

| | Size, as its author gives it | Computer player | Refuses illegal moves | Castling conditions | Tells mate and stalemate |
|---|---|---|---|---|---|
| **lowest.c** | 598 bytes | no | yes | all | no |
| **l1.c** | 772 bytes | no | yes | all | yes, and stops |
| [Super Micro Chess](https://sourceforge.net/p/smmax/blog/), FIDE version | 740 characters | **yes** | most; castling is the exception | [not all](https://sourceforge.net/p/smmax/blog/2014/07/a-milestone-super-micro-plays-with-full-fide-rules-in-799-bytes/), says its author | no |
| [Toledo Nanochess](https://nanochess.org/chess3.html) | 1326 bytes, 1257 without blanks | **yes** | yes | not checked here | not mentioned |
| [micro-Max 1.6](https://home.hccnet.nl/h.g.muller/dwnldpage.html) | 1433 characters | **yes** | yes | looks at attacked squares | no |
| [Toledo Chess](https://nanochess.org/chess1.html), 2005 | 3004 bytes | **yes** | yes | yes, after a later fix | yes |

This is not the same job. The others contain an opponent that searches for good moves; these three do not. The claim is narrower: as far as I know, `l1.c` is the smallest C program that accepts every legal chess move, refuses every illegal one, and ends the game at mate and stalemate. If you know a smaller one, please open an issue. The other programs' columns come from reading their pages and sources, not from running them. No code was taken from them.

## How it works

Everything happens in one function, `X(u)`. It walks all moves of side `u`.
- When `u` is the side to move, every move that has the right shape is played on the board, `X` is called for the other side to see if the king could be taken, and the move is taken back. If it was legal and it is the one typed, it stays.
- When `u` is the other side, `X` only sets `R` if some move takes a king.

| Name | Job |
|---|---|
| `b` | the board: square = rank * 256 + file, `a1` is 0. White positive, Black negative: king 1, pawn 2, knight 3, rook 4, bishop 5, queen 6. Kings, rooks and pawns that never moved have 8 more |
| `k` | the typed line, five characters at most |
| `t`, `u` | side to move, side whose moves are walked: 1 or -1 |
| `e` | square of the pawn that just moved two squares, else 0 (after castling the king's square, which no pawn can use) |
| `R`, `C` | a king can be taken; the player to move is in check |
| `A` | L1: there is a legal move. L2: how many there are |
| `n`, `h` | L2: halfmoves since the last capture or pawn move, and the positions since then |
| `i`, `f`, `x`, `y`, `c` | from, to, direction (-2 to 2 each), steps already made |
| `p`, `q` | the piece, and its kind: king -1, pawn 0, knight 1, rook 2, bishop 3, queen 4 |
| `r`, `o` | the square that is emptied by the move, and what stood on it |

| Expression | What it does |
|---|---|
| `"FF JDF"[q+1]>>x*x+y*y` | `x*x+y*y` is 1 for a straight step, 2 for a diagonal one, 5 for a knight's jump. The letter holds the bits each kind may use |
| `y==u&x+!o` | a pawn goes forward: straight to an empty square, or diagonally onto a piece |
| `!c\|q>1\|o==c*9/p` | the first step; or a piece that slides; or a pawn's second step from home |
| `o%12\|p%9\|C\|R?0:(f=i+x*2)` | castling is a king that walks into its own rook. The walk proves the squares are empty; 12 and 9 are a rook and a king that never moved; `R` is still the answer for the square next to the king |
| `r=q\|i+x-e\|u-t?f:e` | en passant: the square that is emptied is not the one the pawn goes to |
| `'1A1A'+i+f*65536^*k&~' \0 '` | from and to written as four characters in one number, compared with the typed ones. Nothing but `a1` to `h8` can match |
| `strcspn("nrb.NRB",k+1)%4+3` | promotion letter to piece; no match gives the queen |
| `d+d/9*247^7<<4*t+4` | screen cell to square, turned around for Black (`l1.c` writes `4*-~t`, the same number) |
| `h[n][d]=…+b[d]*b[d&-4\|4]/99+A*t` (L2) | position key: the piece, 1 more where a rook can still castle, and the number of legal moves signed by the side to move. An en passant capture adds a legal move, so it counts only when it is really legal |
| `s+s%4<5` (L2) | insufficient material: one knight makes `s` 4, bishops set bit 1 or 2 by square colour; a second knight, both colours, a mix or any other piece goes past the limit |

**What the code relies on.** It is C89 as gcc and clang accept it, not strictly conforming C: `X` is called with fewer arguments than it declares, characters are read into an `int` array, and the comparison above expects a little-endian machine. Tested on x86-64 Linux only. The exit status means nothing. The files contain raw control bytes; `.gitattributes` keeps them exact.

## Verification

`bash test/run.sh [games]` needs `gcc`, `clang`, `rustc` and `node`. The judges are the FideLite programs in `test/ref/` and `test/oracle.rs`, the same as in the Python and Rust versions. Last results:

| Check | Result |
|---|---|
| 284 edge positions, every legal move and what follows it | 284/284 for all three |
| 1000 random positions with en passant or castling around the kings | 1000/1000 for all three |
| perft, six chessprogramming.org positions, depth 3 or 4 | 6/6 for all three |
| 32 targeted games; gcc and clang, `-O0` and `-O2` | 32/32 for all three |
| lines that are no move, typed before every move: wrong squares, signs, control bytes, invalid UTF-8, up to 100,000 characters | none accepted, no crash |
| random games, L1, gcc and clang `-O2` | 300/300: 33 `B#`, 18 `W#`, 28 `SM`, 221 cut off |
| random games, L2, gcc and clang `-O2` | 300/300: 162 `IM`, 51 `50`, 31 `SM`, 26 `B#`, 20 `W#`, 10 `3R` |
| random games, Lowest, gcc and clang `-O2` | 300/300, boards compared |
| random games, gcc and clang `-O0` | L1 40/40, L2 40/40, Lowest 40/40 |
| address and undefined-behaviour sanitizers, gcc and clang, on the targeted games and the bad lines | silent |

The move generators are checked with the golfed functions plus two mechanical changes made by the script: legal moves are noted down, and empty squares are skipped to save time. Everything else runs the files as they are.

Two traps that random games did not show, 100 of them with either mistake put back in. After a pawn moves two squares, the pawn beside it still attacks: an early version mixed this up with en passant and let the king step into check. And L2 counted a repetition wrongly if a check had been answered just before. `test/sequences.txt` now has a game for each.

---

# Türkçe

**Golflenmiş C ile hareket kuralları tam satranç: her yasal hamle ve yalnız yasal hamleler 598 bayt, mat ve patla 772, beraberlik kurallarıyla 991.**

| Sürüm | Kurallar | C | Python | JavaScript, terminal | Rust |
|---|---|---|---|---|---|
| **Lowest** | bütün hamleler, bütün şartlarıyla rok, geçerken alma, her taşa terfi; gerisini reddeder | **598 B** `lowest.c` | – | – | – |
| **L1** | Lowest + şah, mat ve pat gösterilir, oyun biter | **772 B** `l1.c` | 974 B | 1191 B | 1782 B |
| **L2** (noblocked) | L1 + üçlü tekrar, 50 hamle kuralı, yetersiz malzeme | **991 B** `l2.c` | 1213 B | 1438 B | 2201 B |

Hepsi tam programdır, `wc -c` ile ölçüldü: hamleleri okur, tahtayı çizer, L1 ve L2'de oyunu bitirir. L1 ve L2'nin ekranı [Python-Chess](https://github.com/cuneytinan/Python-Chess), [Rust-Chess](https://github.com/cuneytinan/Rust-Chess) ve `test/ref/` içindeki JavaScript programlarıyla bayt bayt aynıdır. Bunlar [FideLite](https://github.com/cuneytinan/FideLite)'ın terminal sürümleridir: L1 değiştirilmedi; L2'de kilitli pozisyon dedektörü yok ve oyun `5R` ile `75` yerine üçüncü tekrarda (`3R`) ve 50 hamlede (`50`) biter. FIDE'de bu iki beraberliği oyuncu talep eder; burada talep yok, oyunu program bitirir.

**Bunlar hakemdir, rakip değil.** İki kişi oynar, program kuralları uygular. İçlerinde oynayan bir bilgisayar yok.

## Başlangıç

```
gcc -std=gnu89 l1.c -o l1
./l1
```

ya da `clang -std=gnu89 l1.c -o l1`. **`-std=gnu89` bayrağı şart:** kod, tipi yazılmamış fonksiyon ve değişkenler kullanıyor; yeni C standartları bunu kaldırdı. Uyarı çıkması beklenir. Başlık dosyası ve başka bayrak yok; yalnız C standart kütüphanesinin fonksiyonları var.

`e2e4` yazıp Enter'a basın. Terfi: `e7e8n` (`r`, `b`, `n`; başka her şey vezir). Yasa dışı ya da okunamayan satır yok sayılır. Ctrl-D programı bitirir.

| | L1, L2 | Lowest |
|---|---|---|
| Tahta | temizlenip sıradaki oyuncunun tarafından yeniden çizilir | yazılan her satırdan sonra 8 düz satır, Beyaz altta; ilk satırdan önce bir şey yok |
| Bildirim | `C!` şah, `W#` `B#` mat, `SM` pat; L2'de ayrıca `IM` yetersiz malzeme, `3R` üçlü tekrar, `50` 50 hamle ve `M=` `R=` sayaçları | yok; mattan sonra her hamleyi reddeder |
| Girdi | büyük ya da küçük harf, hamle satırın başında | yalnız küçük harf, hamleden önceki boşluklar ve boş satırlar atlanır |

## En küçük C satranç programlarının yanında

| | Yazarının verdiği boyut | Oynayan bilgisayar | Yasa dışı hamleyi reddeder | Rok şartları | Mat ve patı bildirir |
|---|---|---|---|---|---|
| **lowest.c** | 598 bayt | yok | evet | hepsi | hayır |
| **l1.c** | 772 bayt | yok | evet | hepsi | evet, ve durur |
| [Super Micro Chess](https://sourceforge.net/p/smmax/blog/), FIDE sürümü | 740 karakter | **var** | çoğunu; rok istisna | yazarına göre [hepsi değil](https://sourceforge.net/p/smmax/blog/2014/07/a-milestone-super-micro-plays-with-full-fide-rules-in-799-bytes/) | hayır |
| [Toledo Nanochess](https://nanochess.org/chess3.html) | 1326 bayt, boşluksuz 1257 | **var** | evet | burada denetlenmedi | belirtilmiyor |
| [micro-Max 1.6](https://home.hccnet.nl/h.g.muller/dwnldpage.html) | 1433 karakter | **var** | evet | saldırı altındaki karelere bakıyor | hayır |
| [Toledo Chess](https://nanochess.org/chess1.html), 2005 | 3004 bayt | **var** | evet | evet, sonraki bir düzeltmeyle | evet |

Yapılan iş aynı değil. Ötekilerin içinde iyi hamle arayan bir rakip var, bu üçünde yok. İddia daha dar: bildiğim kadarıyla `l1.c`, her yasal satranç hamlesini kabul eden, her yasa dışı hamleyi reddeden ve mat ile patta oyunu bitiren en küçük C programı. Daha küçüğünü biliyorsanız lütfen issue açın. Öteki programların sütunları sayfaları ve kaynakları okunarak dolduruldu, çalıştırılarak değil. Onlardan kod alınmadı.

## Nasıl çalışıyor

Her şey tek bir fonksiyonda olur: `X(u)`, `u` tarafının bütün hamlelerini dolaşır.
- `u` sıradaki tarafsa, şekli uygun her hamle tahtada oynanır, şah alınabiliyor mu diye karşı taraf için `X` çağrılır ve hamle geri alınır. Yasalsa ve yazılan hamleyse kalır.
- `u` öteki tarafsa, `X` yalnızca bir hamle şah alıyorsa `R`'yi 1 yapar.

| Ad | Görevi |
|---|---|
| `b` | tahta: kare = sıra * 256 + sütun, `a1` 0. Beyaz artı, Siyah eksi: şah 1, piyon 2, at 3, kale 4, fil 5, vezir 6. Hiç oynamamış şah, kale ve piyonda 8 fazlası |
| `k` | yazılan satır, en çok beş karakter |
| `t`, `u` | sıradaki taraf, hamleleri dolaşılan taraf: 1 ya da -1 |
| `e` | az önce iki kare giden piyonun karesi, yoksa 0 (roktan sonra şahın karesi; hiçbir piyonun işine yaramaz) |
| `R`, `C` | bir şah alınabiliyor; sıradaki oyuncu şahta |
| `A` | L1: yasal hamle var. L2: kaç tane var |
| `n`, `h` | L2: son taş alma ya da piyon hamlesinden beri yarım hamleler ve o zamandan beri pozisyonlar |
| `i`, `f`, `x`, `y`, `c` | nereden, nereye, yön (her biri -2 ile 2 arası), atılmış adım sayısı |
| `p`, `q` | taş ve türü: şah -1, piyon 0, at 1, kale 2, fil 3, vezir 4 |
| `r`, `o` | hamlenin boşalttığı kare ve orada duran taş |

| İfade | Ne yapar |
|---|---|
| `"FF JDF"[q+1]>>x*x+y*y` | `x*x+y*y` düz adımda 1, çaprazda 2, at sıçramasında 5'tir. Harfin bitleri o türün hangilerini kullanabildiğini tutar |
| `y==u&x+!o` | piyon ileri gider: düz giderse boş kareye, çapraz giderse taşın üstüne |
| `!c\|q>1\|o==c*9/p` | ilk adım; ya da kayan taş; ya da piyonun yerinden ikinci adımı |
| `o%12\|p%9\|C\|R?0:(f=i+x*2)` | rok, kendi kalesine yürüyen şahtır. Yürüyüş aradaki karelerin boş olduğunu gösterir; 12 ve 9 hiç oynamamış kale ve şahtır; `R` hâlâ şahın yanındaki karenin cevabıdır |
| `r=q\|i+x-e\|u-t?f:e` | geçerken alma: boşalan kare, piyonun gittiği kare değildir |
| `'1A1A'+i+f*65536^*k&~' \0 '` | nereden ve nereye, tek sayıda dört karakter olarak yazılıp yazılanla karşılaştırılır. `a1`-`h8` dışında hiçbir şey tutmaz |
| `strcspn("nrb.NRB",k+1)%4+3` | terfi harfinden taşa; eşleşme yoksa vezir |
| `d+d/9*247^7<<4*t+4` | ekran hücresinden kareye, Siyah için ters (`l1.c` aynı sayıyı `4*-~t` diye yazar) |
| `h[n][d]=…+b[d]*b[d&-4\|4]/99+A*t` (L2) | pozisyon anahtarı: taş, hâlâ rok yapabilen kalede 1 fazlası ve sıradaki tarafa göre işaretli yasal hamle sayısı. Geçerken alma yasal hamle sayısını artırır, bu yüzden yalnızca gerçekten yasalsa sayılır |
| `s+s%4<5` (L2) | yetersiz malzeme: tek at `s`'yi 4 yapar, filler kare rengine göre 1 ya da 2 bitini açar; ikinci at, iki renk birden, karışım ya da başka bir taş sınırı aşar |

**Kod neye güveniyor.** Bu, gcc ve clang'ın kabul ettiği C89'dur, standarda harfi harfine uyan C değil: `X` tanımındakinden az argümanla çağrılır, karakterler `int` dizisine okunur ve yukarıdaki karşılaştırma küçük uçlu (little-endian) makine bekler. Yalnız x86-64 Linux'ta denendi. Çıkış kodunun anlamı yok. Dosyalarda ham kontrol baytları var; `.gitattributes` onları olduğu gibi korur.

## Doğrulama

`bash test/run.sh [oyun sayısı]` için `gcc`, `clang`, `rustc` ve `node` gerekir. Hakemler, Python ve Rust sürümlerindekiyle aynı: `test/ref/` içindeki FideLite programları ve `test/oracle.rs`. Son sonuçlar:

| Test | Sonuç |
|---|---|
| 284 kenar pozisyonu, her yasal hamle ve sonrası | üçünde de 284/284 |
| şahların çevresinde geçerken alma ya da rok olan 1000 rastgele pozisyon | üçünde de 1000/1000 |
| perft, chessprogramming.org'dan altı pozisyon, derinlik 3 ya da 4 | üçünde de 6/6 |
| 32 hedefli oyun; gcc ve clang, `-O0` ve `-O2` | üçünde de 32/32 |
| her hamleden önce yazılan, hamle olmayan satırlar: yanlış kareler, işaretler, kontrol baytları, bozuk UTF-8, 100.000 karaktere kadar | hiçbiri kabul edilmedi, çökme yok |
| rastgele oyunlar, L1, gcc ve clang `-O2` | 300/300: 33 `B#`, 18 `W#`, 28 `SM`, 221 yarıda kesilen |
| rastgele oyunlar, L2, gcc ve clang `-O2` | 300/300: 162 `IM`, 51 `50`, 31 `SM`, 26 `B#`, 20 `W#`, 10 `3R` |
| rastgele oyunlar, Lowest, gcc ve clang `-O2` | 300/300, tahtalar karşılaştırıldı |
| rastgele oyunlar, gcc ve clang `-O0` | L1 40/40, L2 40/40, Lowest 40/40 |
| adres ve tanımsız davranış denetleyicileri (sanitizer), gcc ve clang, hedefli oyunlar ve bozuk satırlarda | sessiz |

Hamle üreteçleri, golflenmiş fonksiyonlara betiğin yaptığı iki mekanik ekle denetlenir: yasal hamleler not edilir, zaman kazanmak için boş kareler atlanır. Geri kalan her test dosyaları olduğu gibi çalıştırır.

Rastgele oyunların göstermediği iki tuzak vardı; hatalar geri konunca 100 rastgele oyun da göstermedi. Bir piyon iki kare gittikten sonra yanındaki piyon hâlâ saldırır: erken bir sürüm bunu geçerken almayla karıştırıp şahın şaha girmesine izin veriyordu. L2 de hemen öncesinde bir şah karşılanmışsa tekrarı yanlış sayıyordu. Artık ikisi için de `test/sequences.txt` içinde birer oyun var.
