/// Catálogo fijo de equipos (solo nombres). Se elige desde una lista desplegable.
class Equipo {
  final String nombre;
  final String area; // 'Planta' | 'Mina' | 'Otro'
  const Equipo(this.nombre, this.area);
}

const String kOtroEquipo = 'Otro equipo';

const List<Equipo> kEquiposPlanta = [
  Equipo('Generador 450 kVA – 850 A', 'Planta'),
  Equipo('Generador 500 kVA – 1030 A', 'Planta'),
  Equipo('Generador 220 kVA – 450 A', 'Planta'),
  Equipo('Generador 50 kVA – 110 A, N° 1', 'Planta'),
  Equipo('Generador 50 kVA – 110 A, N° 2', 'Planta'),
  Equipo('Retroexcavadora', 'Planta'),
  Equipo('Volqueta 01', 'Planta'),
  Equipo('Volqueta 02', 'Planta'),
  Equipo('Camioneta 01', 'Planta'),
  Equipo('Camioneta 02', 'Planta'),
  Equipo('Camioneta 03', 'Planta'),
];

const List<Equipo> kEquiposMina = [
  Equipo('Bomba de agua', 'Mina'),
  Equipo('Compresor Atlas Copco', 'Mina'),
  Equipo('Generador 65 kVA', 'Mina'),
];

String areaDeEquipo(String nombre) {
  for (final e in [...kEquiposPlanta, ...kEquiposMina]) {
    if (e.nombre == nombre) return e.area;
  }
  return 'Otro';
}
