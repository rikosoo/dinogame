class_name Folhas
extends RefCounted
## A planta de cada lugar, para o mapa mostrar de longe. Feito por: testes.tscn -- bonde folhas gera

const DADOS := {
5: {
"agua": [[Vector2(-12.5109, -245), Vector2(-12.8438, -240), Vector2(-13.488, -235), Vector2(-14.4603, -230), Vector2(-15.7461, -225), Vector2(-17.3002, -220), Vector2(-19.0495, -215), Vector2(-20.8967, -210), Vector2(-22.727, -205), Vector2(-24.4151, -200), Vector2(-25.8337, -195), Vector2(-26.8617, -190), Vector2(-27.3924, -185), Vector2(-27.3412, -180), Vector2(-26.6513, -175), Vector2(-25.2981, -170), Vector2(-23.2921, -165), Vector2(-20.6785, -160), Vector2(-17.5358, -155), Vector2(-13.9716, -150), Vector2(-10.1168, -145), Vector2(-6.11853, -140), Vector2(-2.1315, -135), Vector2(1.69041, -130), Vector2(5.203, -125), Vector2(8.27981, -120), Vector2(10.8191, -115), Vector2(12.7491, -110), Vector2(14.0318, -105), Vector2(14.6642, -100), Vector2(14.6775, -95), Vector2(14.1343, -90), Vector2(13.1237, -85), Vector2(11.7551, -80), Vector2(10.1503, -75), Vector2(8.43529, -70), Vector2(6.73203, -65), Vector2(5.15023, -60)]],
"area": Rect2(-62, -246, 190, 186),
"casas": [Vector2(-6.02911, -211.612), Vector2(-5.25896, -196.222), Vector2(33.1947, -188.981), Vector2(4.93426, -183.703), Vector2(33.1947, -221.019)],
"cercas": [[Vector2(16, -205), 30.0]],
"marcas": [["Torre", Vector2(7, -197)], ["Enfermaria", Vector2(4, -226)], ["Três chifres", Vector2(53.8749, -84)]],
"mato": 70,
"saidas": [["Floresta dos Sussurros", Vector2(10.6, -143)], ["Cidade Abandonada", Vector2(21.2, -171)]],
"vias": [[Vector2(2, 132), Vector2(-2, 112), Vector2(-6, 95), Vector2(14, 101), Vector2(40, 99), Vector2(60, 88), Vector2(76, 66), Vector2(68, 42), Vector2(44, 24), Vector2(19.0009, 8), Vector2(21.2064, -6), Vector2(20.9078, -20), Vector2(20.2834, -34), Vector2(21.3376, -48), Vector2(24.7621, -62), Vector2(29.4841, -76), Vector2(33.1343, -90), Vector2(33.2098, -104), Vector2(28.3648, -118), Vector2(19.191, -132), Vector2(8.09588, -146), Vector2(-1.67846, -160), Vector2(6, -168), Vector2(16, -173), Vector2(14, -195)]]
},
7: {
"area": Rect2(-70, -146, 140, 276),
"marcas": [["Caminhão da Gênesis", Vector2(6.5, 18)], ["Portão", Vector2(0, -118)]],
"mato": 150,
"saidas": [["Aldeia do Rio", Vector2(4.6, 119)], ["Cidade Abandonada", Vector2(0, -138)]],
"vias": [[Vector2(0, 128), Vector2(0, -145)]]
},
8: {
"area": Rect2(-84, -98, 168, 194),
&"marcas": [["Casa aberta", Vector2(-10.2, 46)], ["Correio", Vector2(-10, -6)], ["Praça", Vector2(24, 9)], ["HOSPITAL", Vector2(-68, -20)], ["ESCOLA", Vector2(68, -20)]],
"quadras": [Rect2(-84, -98, 168, 194)],
"ruas": [Rect2(-7.6, -84, 15.2, 166), Rect2(-70, -26.6, 140, 13.2), Rect2(6, -14, 37, 47)],
&"saidas": [["Aldeia do Rio", Vector2(5.8, 76)], ["O Centro", Vector2(0, -78)]]
},
9: {
"area": Rect2(-84, -172, 168, 222),
"quadras": [Rect2(-84, -172, 168, 222)],
"ruas": [Rect2(-7.6, -158, 15.2, 180), Rect2(-70, -58.6, 140, 13.2), Rect2(-7.6, 0, 15.2, 46)],
&"saidas": [["Cidade Abandonada", Vector2(5.6, 42.4)]]
},
11: {
"area": Rect2(-53, -67, 106, 138),
"quadras": [Rect2(-53, -67, 106, 138)],
"ruas": [Rect2(-39, 43, 78, 14), Rect2(-39, -3, 78, 14), Rect2(-39, -53, 78, 14), Rect2(-39, -53, 14, 110), Rect2(25, -53, 14, 110)]
},
12: {
"agua": [[Vector2(9, -31), Vector2(-2, -30), Vector2(-11, -26), Vector2(-17, -34), Vector2(-24, -42), Vector2(-22, -51), Vector2(-15, -57), Vector2(-12, -60.5)]],
"area": Rect2(-48, -92, 96, 178),
"marcas": [["Bombas", Vector2(8, -18)], ["Laboratório", Vector2(-8, -69)]],
"mato": 110
},
15: {
"area": Rect2(-48, -108, 96, 148),
"marcas": [["Ninho", Vector2(8.6, -66)], ["Torre", Vector2(0, -86)]],
"mato": 110
},
16: {
"area": Rect2(-80, -128, 160, 206),
"marcas": [["Posto", Vector2(0, 6)]],
"mato": 110
},
17: {
"area": Rect2(-67.2, -108, 134.4, 192),
"marcas": [["Cabana", Vector2(5, -26)]],
"mato": 110
}
}
