.model small            ; Bellek modelini 'small' (kucuk) olarak ayarlar (1 kod, 1 veri segmenti)
.stack 100h             ; 256 byte'lik (100 hex) yigin (stack) bellek alani ayirir

.data                   ; Degiskenlerin ve metinlerin tanimlandigi veri bolumu
    hak             db 5    ; Oyuncunun toplam sut atma hakki (Baslangic: 5)
    gol             db 0    ; Oyuncunun attigi gol sayisi (Baslangic: 0)
    top_sat         db 22   ; Topun baslangic satir kordinati (Y ekseni)
    top_sut         db 40   ; Topun baslangic sutun kordinati (X ekseni)
    k_sut           db 40   ; Kalecinin baslangic sutun kordinati
    k_hedef         db 40   ; Kalecinin gitmek istedigi hedef kordinat
    k_yon           db 1    ; Kalecinin hareket yonu (1: Sag, 0: Sol)
    secim           db ?    ; Kullanicinin klavyeden girdigi yon secimi (1,2 veya 3)
    ruzgar          db 0    ; Ruzgarin yonu ve siddeti (0: Yok, 1: Sol, 2: Sag)
    k_sayac         db 0    ; Kalecinin hareket hizini ayarlamak icin kullanilan sayac
    h_gecikme       dw 2    ; Oyunun genel hiz ve gecikme ayari

    ; Ekranda gosterilecek metin mesajlari (DOS kesmesi $ isaretine kadar okur)
    msg_skor        db 'HAK: $'
    msg_gol_s       db '  GOL: $'
    msg_sec         db 'YON SEC (1-SOL,2-ORTA,3-SAG): $'
    msg_kurtar      db '--- KURTARILDI! ---$'
    msg_gol_y       db '--- GOOOOOOOL! ---$'
    msg_disari      db '--- DISARI GITTI! ---$'
    msg_bitis       db 'OYUN BITTI. SKORUN: $'
    msg_oran        db ' / 5$'
    msg_temizle     db '     $'
    
    ; Ruzgar durumu mesajlari
    msg_r_yok       db ' RUZGAR: YOK  $'
    msg_r_sol       db ' RUZGAR: <--- $'
    msg_r_sag       db ' RUZGAR: ---> $'

    ; Grafiksel cizim elemanlari
    direk_ust       db '===================================$' ; Kale ust diregi
    direk_yan       db 'I$'                                    ; Kale yan diregi
    gk_res          db '[O_O]$'                                ; Kaleci figurunun cizimi
    top_res         db 'o$'                                    ; Top figurunun cizimi

.code                   ; Kod segmentinin (programin calisacagi kisim) baslangici
main proc               ; Ana prosedurun baslamasi
    mov ax, @data       ; Veri segmentinin (data) adresini AX'e yukle
    mov ds, ax          ; AX'teki adresi DS (Data Segment) kaydedicisine aktar

OYUN_DONGUSU:           ; Her yeni sutta buraya donulur
    call CLEAR_SCREEN   ; Ekrani temizleyen fonksiyonu cagir
    mov top_sat, 22     ; Topu baslangic satirina yerlestir
    mov top_sut, 40     ; Topu ekranin ortasina (sutun 40) yerlestir

    call SKOR_TABELASI  ; Kalan hakki ve golu ekrana yazdiran fonksiyonu cagir
    call KALE_CIZ       ; Kaleyi ekrana cizen fonksiyonu cagir

    ; --- Ruzgar Belirle ve Yazdir ---
    mov ah, 00h         ; Sistem saatini okumak icin hazirlik
    int 1Ah             ; BIOS saat kesmesini cagir
    and dl, 03h         ; DL kaydedicisindeki degerin sadece son 2 bitini al (0, 1, 2 veya 3 cikar)
    mov ruzgar, dl      ; Uretilen bu rastgele sayiyi ruzgar degiskenine ata

    mov dh, 1           ; Imleci satir 1'e konumlandir
    mov dl, 0           ; Imleci sutun 0'a konumlandir
    call SET_CURSOR     ; Imleci ayarlayan fonksiyonu cagir
    cmp ruzgar, 1       ; Ruzgar degeri 1 (Sol) mi diye kontrol et
    je R_SOL_YAZ        ; Eger 1 ise R_SOL_YAZ etiketine atla
    cmp ruzgar, 2       ; Ruzgar degeri 2 (Sag) mi diye kontrol et
    je R_SAG_YAZ        ; Eger 2 ise R_SAG_YAZ etiketine atla
    lea dx, msg_r_yok   ; Degilse (0 veya 3) 'Ruzgar Yok' mesajinin adresini DX'e yukle
    jmp R_YAZ_BITIR     ; Mesaji ekrana yazdirma adimina atla
R_SOL_YAZ: lea dx, msg_r_sol ; Sola dogru ruzgar mesajini DX'e yukle
    jmp R_YAZ_BITIR     ; Mesaji yazdirmaya atla
R_SAG_YAZ: lea dx, msg_r_sag ; Saga dogru ruzgar mesajini DX'e yukle
R_YAZ_BITIR:
    mov ah, 09h         ; Karakter dizisini ekrana yazdirma fonksiyonu kodu
    int 21h             ; DOS kesmesini cagirarak ruzgar bilgisini yazdir

    ; --- Vurus Oncesi Hareketli Kaleci ve Klavye Girisi ---
VURUS_BEKLE:
    call GK_HAREKET     ; Kaleciyi hareket ettir
    mov dh, 6           ; Imleci satir 6'ya koy (kalecinin hizasi)
    mov dl, k_sut       ; Imleci kalecinin guncel sutununa koy
    call SET_CURSOR     ; Imleci konumlandir
    lea dx, gk_res      ; Kaleci seklini ([O_O]) DX'e al
    mov ah, 09h         ; Ekrana string yazdirma kodu
    int 21h             ; Kaleciyi ekrana ciz

    mov dh, 23          ; Imleci satir 23'e (ekranin alt kismi) koy
    mov dl, 0           ; Sutun 0
    call SET_CURSOR     ; Imleci konumlandir
    lea dx, msg_sec     ; 'YON SEC' yazisini DX'e al
    mov ah, 09h         ; String yazdirma kodu
    int 21h             ; Mesaji ekrana bas

    mov ah, 01h         ; Klavyeden tusa basilip basilmadigini kontrol etme kodu (beklemesiz)
    int 16h             ; BIOS klavye kesmesi
    jnz TUSA_BASILDI    ; Eger tusa basildiysa (Zero Flag 0 degilse) TUSA_BASILDI'ya atla
    
    call BEKLE_ZAMAN    ; Tusa basilmadiysa biraz bekle (oyunun cok hizli akmamasi icin)
    jmp VURUS_BEKLE     ; Tekrar VURUS_BEKLE kismina don ve kaleciyi hareket ettirmeye devam et

TUSA_BASILDI:
    mov ah, 00h         ; Klavyedeki basilan tusun karakterini okuma (beklemeli)
    int 16h             ; BIOS klavye kesmesi
    sub al, 30h         ; Girilen ASCII karakterini gercek rakama cevir (Orn: '1' -> 1)
    mov secim, al       ; Bu degeri 'secim' degiskenine kaydet

    ; Sut Animasyonu
    mov cx, 16          ; Animasyon dongusu 16 adim surecek (Top kaleye varana kadar)
ANIM_DONGU:
    push cx             ; CX sayacini yigina kaydet (icerde baska islem yaparken bozulmasin)
    call TOP_SIL        ; Topun onceki konumundaki karakteri sil

    dec top_sat         ; Topu bir satir yukari (kaleye dogru) tasi
    cmp secim, 1        ; Oyuncu 1'i (Sol) secti mi?
    je GIT_SOL          ; Sectiyse GIT_SOL'a atla
    cmp secim, 3        ; Oyuncu 3'u (Sag) secti mi?
    je GIT_SAG          ; Sectiyse GIT_SAG'a atla
    jmp RUZGAR_BAS      ; 2'yi (Orta) sectiyse topun yonunu degistirme, ruzgara gec
GIT_SOL: dec top_sut    ; Topun X kordinatini azalt (Sola git)
    jmp RUZGAR_BAS      ; Ruzgar hesabina gec
GIT_SAG: inc top_sut    ; Topun X kordinatini artir (Saga git)

RUZGAR_BAS:
    mov ax, cx          ; Dongu sayacini AX'e kopyala
    test ax, 01h        ; Sayac tek sayi mi cift sayi mi diye kontrol et
    jnz GK_ADIMI        ; Eger tek sayiysa (ruzgar her adimda degil, 2 adimda 1 etki etsin diye) atla
    cmp ruzgar, 1       ; Ruzgar yonu 1 (Sol) mi?
    je R_S              ; Oyleyse R_S'ye atla
    cmp ruzgar, 2       ; Ruzgar yonu 2 (Sag) mi?
    je R_G              ; Oyleyse R_G'ye atla
    jmp GK_ADIMI        ; Ruzgar yoksa atla
R_S: dec top_sut        ; Ruzgar topu sola surukluyor
    jmp GK_ADIMI        ; Kaleci adimina gec
R_G: inc top_sut        ; Ruzgar topu saga surukluyor

GK_ADIMI:
    inc k_sayac         ; Kalecinin hareket sayacini artir
    cmp k_sayac, 2      ; Sayac 2 oldu mu? (Kaleci topa gore daha yavas hareket etsin diye)
    jne CIZ_YERI        ; Olmadiysa cizim asamasina atla
    mov k_sayac, 0      ; Olduysa sayaci sifirla
    call GK_HAREKET     ; Kalecinin yeni konumunu hesapla

CIZ_YERI:
    mov dh, 6           ; Kaleci satiri
    mov dl, k_sut       ; Kaleci sutunu
    call SET_CURSOR     ; Imleci oraya tasi
    lea dx, gk_res      ; Kaleci grafik kodunu hazirla
    mov ah, 09h         ; String yazdir
    int 21h             ; Ekrana ciz

    mov dh, top_sat     ; Topun guncel satiri
    mov dl, top_sut     ; Topun guncel sutunu
    call SET_CURSOR     ; Imleci oraya tasi
    lea dx, top_res     ; Topun resmini 'o' hazirla
    mov ah, 09h         ; String yazdir
    int 21h             ; Ekrana ciz

    call BEKLE_ZAMAN    ; Top ve kaleci cizildikten sonra bir an bekle
    pop cx              ; CX (dongu) sayacini yigindan geri al
    loop ANIM_DONGU     ; CX'i bir azalt, eger 0 degilse ANIM_DONGU basina don

    call SONUC_EKRANI   ; Top kaleye ulasti, sonucu hesapla ve goster

    dec hak             ; Toplam atis hakkini 1 azalt
    cmp hak, 0          ; Haklar bitti mi?
    jne KOPRU_ZIPLA     ; Bitmediyse KOPRU_ZIPLA uzerinden basa don (Mesafe uzak oldugundan kopru kullanilir)

    ; Oyun bitis islemleri
    call CLEAR_SCREEN   ; Ekrani temizle
    mov dh, 10          ; Satir 10
    mov dl, 25          ; Sutun 25
    call SET_CURSOR     ; Imleci ortaya tasi
    lea dx, msg_bitis   ; Bitis yazisini ekrana basmak icin ayarla
    mov ah, 09h         ; String fonksiyonu
    int 21h             ; Yazdir
    mov al, gol         ; Atilan gol sayisini AL'ye al
    add al, 30h         ; Golu ASCII karakterine cevir (sayi+48)
    mov ah, 02h         ; Tek karakter yazdirma fonksiyonu
    mov dl, al          ; Yazdirilacak karakteri DL'ye koy
    int 21h             ; Yazdir
    lea dx, msg_oran    ; ' / 5' oran yazisini ayarla
    mov ah, 09h         ; String fonksiyonu
    int 21h             ; Yazdir

    mov ah, 4ch         ; Programi guvenlice sonlandirma ve DOS'a donme kodu
    int 21h             ; Cikis yap

KOPRU_ZIPLA: jmp OYUN_DONGUSU ; 128 byte limitini asmamak icin kullanilan ziplama koprusu
main endp               ; Ana prosedurun sonu

; --- YARDIMCI FONKSIYONLAR ---

BEKLE_ZAMAN PROC        ; Gecikme yaratan zamanlayici fonksiyon
    push ax             ; Degisen kaydedicileri yigina at (ana program bozulmasin)
    push bx
    push cx
    push dx
    mov ah, 00h         ; Sistem saatini okuma istegi
    int 1Ah             ; Saati oku (tick degeri DX'te doner)
    mov bx, dx          ; Okunan zamani BX'e kaydet
    add bx, h_gecikme   ; Gecikme miktarini mevcut zamana ekle (hedef zaman = bx)
W_L: mov ah, 00h        ; Tekrar saati oku
    int 1Ah
    cmp dx, bx          ; Su anki zaman hedef zamana (bx) ulasti mi?
    jl W_L              ; Ulasmadiysa donguye (W_L) geri don ve beklemeye devam et
    pop dx              ; Yigindan kaydedicileri geri al
    pop cx
    pop bx
    pop ax
    ret                 ; Fonksiyondan cik ve cagrildigi yere don
BEKLE_ZAMAN ENDP

GK_HAREKET PROC         ; Kalecinin (GK-Goalkeeper) sag/sol hareketini kontrol eden fonsiyon
    mov dh, 6           ; Imleci kaleci satirina tasi
    mov dl, k_sut       ; Guncel sutunu al
    call SET_CURSOR
    lea dx, msg_temizle ; Eski kaleciyi ekrandan silmek icin bosluk karakterlerini hazirla
    mov ah, 09h
    int 21h             ; Bosluklari yazdirarak sil
    cmp k_yon, 1        ; Kalecinin hareket yonu sag (1) mi?
    je K_S              ; Oyleyse K_S'ye atla
    dec k_sut           ; Degilse kalecinin X kordinatini azalt (sola git)
    cmp k_sut, 23       ; Kaleci sol direge carpti mi?
    jle K_Y_D           ; Carptiysa veya disina ciktaysa K_Y_D'ye (yon degistirme) atla
    ret                 ; Sorun yoksa fonksiyondan cik
K_S: inc k_sut          ; Kalecinin X kordinatini artir (saga git)
    cmp k_sut, 51       ; Kaleci sag direge carpti mi? (56 - 5 karakter boyu = 51 sinir)
    jge K_Y_D           ; Carptiysa K_Y_D'ye atla
    ret                 ; Sorun yoksa cik
K_Y_D: xor k_yon, 1     ; Kalecinin yon degiskenini tersine cevir (1 ise 0, 0 ise 1 yap)
    ret                 ; Fonksiyondan cik
GK_HAREKET ENDP

SONUC_EKRANI PROC       ; Sutun gol olup olmadigini anlayan fonksiyon
    cmp top_sut, 22     ; Topun sutun kordinati sol direkten kucuk veya direge esit mi?
    jle DIS             ; <-- DÜZELTME: 'jl' yerine 'jle' kullandik (Direge carpma=DISARI)
    cmp top_sut, 56     ; Topun sutun kordinati sag direkten buyuk veya direge esit mi?
    jge DIS             ; <-- DÜZELTME: 'jg' yerine 'jge' kullandik (Direge carpma=DISARI)
    
    mov al, top_sut     ; Topun kordinatini AL'ye al
    mov bl, k_sut       ; Kalecinin kordinatini BL'ye al
    cmp al, bl          ; Top kaleciden solda mi?
    jl GOOL             ; Oyleyse carpmamistir, GOOL'e atla
    add bl, 4           ; Kalecinin genisligini hesaba kat (4 karakter)
    cmp al, bl          ; Top kalecinin saginda mi?
    jg GOOL             ; Oyleyse carpmamistir, GOOL'e atla
    
    ; Usttekiler tutmadiysa top kalecinin genisligi arasina denk gelmistir (Kurtaris)
    mov dh, 12          ; Ekranin ortasina in
    mov dl, 25          ; Ortala
    call SET_CURSOR
    lea dx, msg_kurtar  ; 'KURTARILDI' mesajini hazirla
    mov ah, 09h
    int 21h             ; Yazdir
    jmp BEKLE_SON       ; Sonuc ekraninda beklemeye atla
DIS:
    mov dh, 12          ; Ekrani ortala
    mov dl, 25
    call SET_CURSOR
    lea dx, msg_disari  ; 'DISARI GITTI' mesajini hazirla
    mov ah, 09h
    int 21h             ; Yazdir
    jmp BEKLE_SON       ; Bitis beklemesine gec
GOOL:
    inc gol             ; Gol sayacini 1 artir
    mov dh, 12          ; Ekrani ortala
    mov dl, 30
    call SET_CURSOR
    lea dx, msg_gol_y   ; 'GOOOOOOOL' mesajini hazirla
    mov ah, 09h
    int 21h             ; Yazdir
    cmp h_gecikme, 1    ; Oyun hizini kontrol et
    jle BEKLE_SON       ; Eger 1 veya altindaysa hizi dusurme
    dec h_gecikme       ; Her golde oyunun hiz gecikmesini azalt (Oyun hizlansin)
BEKLE_SON:
    mov cx, 12          ; Mesajin ekranda kalma suresi icin dongu ayarla
W_F: call BEKLE_ZAMAN   ; Bekleme fonksiyonunu cagir
    loop W_F            ; 12 kere bekleyerek mesaji ekranda tut
    ret                 ; Fonksiyondan cik
SONUC_EKRANI ENDP

CLEAR_SCREEN PROC       ; CMD/DOS ekranini temizleyen fonksiyon
    mov ah, 00h         ; Video modu ayarlama kodu
    mov al, 03h         ; 80x25 Standart metin modu (Bu islem ayni zamanda ekrani temizler)
    int 10h             ; BIOS Video kesmesini cagir
    ret                 ; Cik
CLEAR_SCREEN ENDP

SET_CURSOR PROC         ; Imleci DH (Satir) ve DL (Sutun) kordinatlarina tasiyan fonksiyon
    mov ah, 02h         ; Imlec konumu belirleme kodu
    mov bh, 00h         ; Ekran sayfasi numarasi (Genelde 0'dir)
    int 10h             ; BIOS Video kesmesi
    ret                 ; Cik
SET_CURSOR ENDP

KALE_CIZ PROC           ; Kalenin ust ve yan direklerini ekrana cizen fonksiyon
    ; Ust direk
    mov dh, 5           ; Satir 5
    mov dl, 22          ; Sutun 22
    call SET_CURSOR     ; Imleci konumlandir
    lea dx, direk_ust   ; '=====' karakterlerini iceren degiskeni hazirla
    mov ah, 09h
    int 21h             ; Yazdir
    
    ; Yan direkler
    mov cx, 4           ; Yan direklerin uzunlugu (4 karakter)
    mov dh, 6           ; Cizmeye satir 6'dan basla
D_C: 
    push cx             ; Dongu sayacini koru
    push dx             ; Kordinatlari (DH) koru
    
    mov dl, 22          ; Sol direk icin sutun 22
    call SET_CURSOR
    lea dx, direk_yan   ; 'I' karakteri
    mov ah, 09h
    int 21h             ; Ekrana yazdir
    
    pop dx              ; DH ve DL'yi geri al (Satir hizasini kaybetmemek icin)
    push dx             ; Tekrar sakla
    
    mov dl, 56          ; Sag direk icin sutun 56
    call SET_CURSOR
    lea dx, direk_yan   ; 'I' karakteri
    mov ah, 09h
    int 21h             ; Ekrana yazdir
    
    pop dx              ; Kordinatlari geri al
    inc dh              ; Bir alt satira gec (diger dikme parcalari icin)
    pop cx              ; Dongu sayacini geri al
    loop D_C            ; CX bitene kadar (4 kez) yan direkleri ciz
    ret                 ; Fonksiyondan cik
KALE_CIZ ENDP

SKOR_TABELASI PROC      ; Ekranin sol ust kosesine mevcut durumu yazdiran fonksiyon
    mov dh, 0           ; Satir 0
    mov dl, 0           ; Sutun 0
    call SET_CURSOR
    lea dx, msg_skor    ; 'HAK: ' yazisini ayarla
    mov ah, 09h
    int 21h             ; Yazdir
    mov al, hak         ; Kalan hak degerini AL'ye al
    add al, 30h         ; ASCII koda cevir
    mov ah, 02h
    mov dl, al          ; Rakam karakterini yazdir
    int 21h
    lea dx, msg_gol_s   ; '  GOL: ' yazisini ayarla
    mov ah, 09h
    int 21h             ; Yazdir
    mov al, gol         ; Atilan gol sayisini al
    add al, 30h         ; ASCII koda cevir
    mov ah, 02h
    mov dl, al          ; Rakam karakterini yazdir
    int 21h
    ret                 ; Cik
SKOR_TABELASI ENDP

TOP_SIL PROC            ; Animasyon sirasinda topun arkasinda iz birakmamasi icin silici
    mov dh, top_sat     ; Topun eski satiri
    mov dl, top_sut     ; Topun eski sutunu
    call SET_CURSOR     ; Imleci o bolgeye tasi
    mov ah, 02h         ; Karakter yazdirma kodu
    mov dl, ' '         ; Bosluk karakterini hazirla
    int 21h             ; Ekrana bas (Topun eski resmini boslukla siler)
    ret                 ; Cik
TOP_SIL ENDP

end main                ; Kod dosyasinin sonu