/// Los colores de Empalizada y las caras que pone su gente. Lo usan el mapa, los retratos y los paneles.
library;

import 'package:material_ui/material_ui.dart';

import 'aldea_reglas.dart';

const nieve = Color(0xFFF1F3F5), tintaA = Color(0xFF261A1C), pizarra = Color(0xFF503C31), humo = Color(0xFF7D869B), brasa = Color(0xFFE8823A), rojoA = Color(0xFFB3202E), verdeA = Color(0xFF3F7F58);

/// Lo que hay que mirar ya. Y el color de cada forma de gobierno en sus banderas.
const alarma = Color(0xFFFF5B4F), banderas = {Gobierno.democracia: Color(0xFF3E74A8), Gobierno.dictadura: Color(0xFF454A5C), Gobierno.comunismo: rojoA};

/// La ropa dice el oficio.
const ropa = <Oficio, Color>{
  Oficio.cazador: Color(0xFF8A6238), Oficio.pescador: Color(0xFF3E74A8), Oficio.carnicero: Color(0xFFA34B4B), Oficio.lenador: Color(0xFFC2512F), Oficio.constructor: Color(0xFFD9A441), Oficio.herrero: Color(0xFF565C72), //
  Oficio.guardia: Color(0xFF34477F), Oficio.sanador: Color(0xFFE9EDF2), Oficio.educador: Color(0xFF7D62A8), Oficio.inventor: Color(0xFF2F8C86), Oficio.explorador: Color(0xFF6C8A3A), Oficio.hogar: Color(0xFFD98CA4), Oficio.cantero: Color(0xFF8C8470),
};

Color colorDe(Oficio? o) => ropa[o] ?? humo;

/// El abrigo de quien gobierna, a elegir.
const abrigos = [Color(0xFFC62F3B), Color(0xFF2F6FB0), Color(0xFFE0A63E), Color(0xFF7D62A8), Color(0xFF2F8C6E), Color(0xFF2B2E3D)];
const pelos = [Color(0xFF33221C), Color(0xFF6B4229), Color(0xFF9C6636), Color(0xFFD6A558), Color(0xFF24242E), Color(0xFF8F402B), Color(0xFFDADDE3)];
const pieles = [Color(0xFFF6D3B4), Color(0xFFE2B28A), Color(0xFFB98660), Color(0xFF85593F)];
bool conBarba(Persona p) => !p.menor && p.id % 3 > 0 && nombresConBarba.contains(p.nombre);

/// La cara que pone. Se ve en el mapa y en el retrato.
enum Cara { normal, alegre, triste, enfado, susto }

Cara caraDe(Persona p) => p.miedo > 55 || p.hace == Hace.huye
    ? Cara.susto
    : p.fase > 0 || p.rebelde || p.hace == Hace.pelea || p.hace == Hace.protesta || p.huelga > 0 && p.apoyo < 30
        ? Cara.enfado
        : p.hace == Hace.duelo || p.animo < 45 || p.enferma
            ? Cara.triste
            : p.animo > 72 || p.hace == Hace.boda
                ? Cara.alegre
                : Cara.normal;
