#!/bin/bash
# ============================================================
#   ZAINWOLF TOKEN SERVER - PROTECTED BUILD
#   Telegram: https://t.me/wolfesim
#   This script is protected. Editing is not permitted.
# ============================================================
echo "Loading ZainWolf Token Server..."
_D=$(mktemp)
cat > "$_D" <<'ZW_EOF'
ABzY8(0Uzf0{^vF>vG$+68?{;*dU&oY)ndaGv_pNlo`iX5>H*(W2;FMRn<TwC^4b{1^_LqP2T-10P5x_r|G1nXDn%N*c-lGK77y^
<)SfSdO{w;JC=(#vdEw(r(D1dSGQc@hp9@4Kve=RyQdwH0_0q9wXfmz)eQu5RN*?G#p7|7#e$oVXl@|lWHwE61yKnNZj#0yXx_>a
BdcVxO=}o?q>jy<A<1MWQ}|D_`DGE3Fayt^QEAmEWWov;#!@nJl96`)$K?W^KHa~1yH6fIa0*tGi(4ocW+KH8BvWz*6JyHQYd}6L
r84lGY5uC$ySnBdDz42dCenhd1F$ro8?RcaqR2;a$&}_xU8K3+2jD)2A2g{sW}-Mtb1^2QcllGNdjoBtUka2GjBbh&E3Nnf2|<V%
D45ppD%kC1*dl;W$}>pi@MWhLXkKJB)jky(T{`J_=)akSD}J6q<w)?r`iH^h*}^B5uC3U|DQhm$q2juf0_{C+J`RsP!_p_{I#)VC
n!;vMVx{lwp(o2E1yzhus6`l$xe2I0?g09f4#IwO5No6IGFW?wCsu{A89eX4KDjtQqniOZ^=)V8IYwl2x=nVzsKw_*`xLq08qeq#
%kv?V3JS>aB9vSNzK)?iawRhO%oM*%cxm88Uhu9oFJvXsj#5(n#i5@YT1IBicVhp?Lag{q-txdHga8jgV-poTsx)uG2x|c>GuZRK
z&j1OoNWYp0CY}6U>dUBC)+2B=PEZmpuY(kzn8fPoIfEv0!MSnaxwA(uMMSPxYO3U!uRSslIa4;o{w#o$dqq%#*VH$YBqQAeRl@*
R0_j|iF%8YW6x2;?@XgC@KVyRQM=$`Y$m9P4G<KVEbCwx-c#MW4%@7GhMiGo&FQXga3ROT8P}SP{Z&1H@7cyxE)fU_S))=A(8Htu
#!dV?M1Ow#@yU}AQ7iQDHpJfLRw^V{Z&yHS@kcMT;j^^<yoaVvIZwF7(qFpgy?xUEMdW5c&bUsn<4rC_d*=WlC$_=bI2YzpO=H6p
-fhyq@%9F!bH|e#q?+~$ooi(NT6`zh2z=H6E9PvWN&j5n@1huxHw=rDK3}wF*d)1adbM=G20?tNi76mucu_>8cp+K3LFa;v3Jy^u
<Q%pgAUHDpMNH&uhPaDEk~6)485dOx-d7sY9-FC#x!p6%8^ENV{(R;p)M_64%hvwl4D?f!?s+*%5}Xi*51j-;)SuWNy*7RKCfW-O
4&gL`{gdcjGkUTQPoa_W+eW3(X&hi5!L}qs2|Nz}O=)|1c`}jKX$sGtZ8*PVtiJ(t`P?^B3s8Q85!|dWEQaUR0^w^aVZrNaq%saS
Eq=nxTZq{^MAWgf$7kxJ;PVhRvv!Oaof~Mv@iDRZsm;e^!joxOn>tBMep{cSTl5%gMOQIwYIDsJoY0&p;#J#!`=MkRu7BR0oOj<`
Uc3Nz99*4rI~VjHuznb>6OAj6U~<hn3O!xJsm%lY#MB1&hnfp#yx@l4<2FO+U_QRZMddoD1bRA=(#|Uimsh=IHSud*&%^C9`tltu
t7Z%Hb>;KoULAv59q*$o@+tD)ON3+>?vyFPV8U|i*ICc*J1Cyxvh@4jS#PhA($9_iOr_Y+XTAEM@0Wf)UvRqW9YlkA4}NsF6Ea94
Akx`xIJu9T^EF_JaW3v!z|s`9mO8r>F$?0DQX_3EYlF9J{Z3Ht#v{8tk?za$?ytks%kGQzUNBZ1-w#v))XNM7n_(ypxZH6KjWbP0
9!k^3CMS_1i;;Bn%%O&;ied#Bhatfwp%0P3M6OSyFo5sAg9qTx{Qz`pIo*~$#?6`A9$Ai*=$@_m)u3L^5%)=nTLpf`I3{lUhXbNj
f)uy^lwoX}0!Jri!R{o~?<1?+ZKw3l^@vvTZZWij+P!GB8jaP2ZrS;Kd`}YJpXxOMUP&AydlUTcg+38`YM$O%H&qg=EEj1&KjD(%
J;ne17V-zUYFRfQISLY51LC9b3tYWwATuPT!m0<<)npwFHVL-0k+?*ZZd(A~J`fpOf%TB|Q`0j^mJ_ms-fxE|k9Iem>(`xYxbB>s
z5OSw;!BgA7t6VwOjyBWs~*&Av7d2}!*o&=@SZLBm|^!E;-)ZS@}QnIBPMEI{4IX{54|>M8i)@700
ZW_EOF
python3 -c "import gzip,base64,sys;sys.stdout.buffer.write(gzip.decompress(base64.b85decode(open(sys.argv[1]).read().replace(chr(10),''))))" "$_D" | bash -s -- "$@"
rm -f "$_D"
