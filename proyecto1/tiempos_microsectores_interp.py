"""
Tiempos por microsector, sector y vuelta usando interpolación.

En lugar de asignar cada marcador a la muestra de telemetría más cercana
(hay una cada ~0,26 s), se estima el instante en que el coche pasa por el
marcador entre dos muestras consecutivas.

Después, los microsectores se escalan para que sumen exactamente el tiempo
oficial de cada sector. Así los tiempos de vuelta, y por tanto el orden de los
pilotos, coinciden con los oficiales. Las columnas date_start y date_end
conservan los instantes interpolados, sin ajustar.

Ejecutar desde la raíz del proyecto:
    python proyecto1/tiempos_microsectores_interp.py

Lee:     data/monaco_2023_ver_telemetry.csv, data/monaco_2023_ver_laps.csv
Escribe: data/microsector_times_interp.csv
         data/sector_times_interp.csv
         data/lap_times_reconstructed_interp.csv
"""
import numpy as np
import pandas as pd

# Línea de meta (mediana calculada en media_mediana_pos.py)
META = (-7667.05, -6535.49)

# Marcadores en orden de paso: (x, y, tipo)
MARCADORES = [
    (-6739, -4572, "Microsector"),
    (-3184, -3702, "Microsector"),
    (-2624, -1573, "Microsector"),
    (-1831, -546, "Sector"),
    (-850, -313, "Microsector"),
    (-531, -2412, "Microsector"),  # en marcar_microsectores.py figura 531 (sin signo)
    (-3493, -4314, "Microsector"),
    (-7212, -5849, "Sector"),
    (-6763, -7497, "Microsector"),
    (-6850, -8442, "Microsector"),
    (-7027, -9028, "Microsector"),
]

MARGEN_META = 4  # segundos alrededor del inicio/fin oficial donde buscar la meta
DIST_MAX = 50    # distancia máxima (~5 m) admitida entre marcador y trayectoria


def segundos(col):
    """Convierte fechas ISO a segundos desde 1970."""
    fechas = pd.to_datetime(col, format="ISO8601", utc=True)
    return (fechas - pd.Timestamp("1970-01-01", tz="UTC")).dt.total_seconds()


def instante_paso(t, pos, punto, t_min, t_max):
    """Instante en que la trayectoria pasa más cerca del punto.

    Proyecta el punto sobre cada tramo recto entre dos muestras consecutivas,
    se queda con el tramo más cercano e interpola el tiempo dentro de él.
    """
    a, b = pos[:-1], pos[1:]
    d = b - a
    largo2 = (d ** 2).sum(axis=1)
    largo2[largo2 == 0] = 1
    frac = np.clip(((np.array(punto) - a) * d).sum(axis=1) / largo2, 0, 1)
    dist = np.hypot(*(a + frac[:, None] * d - np.array(punto)).T)
    dist[(t[1:] < t_min) | (t[:-1] > t_max)] = np.inf
    i = dist.argmin()
    return t[i] + frac[i] * (t[i + 1] - t[i]), dist[i]


tel = pd.read_csv("data/monaco_2023_ver_telemetry.csv")
laps_of = pd.read_csv("data/monaco_2023_ver_laps.csv")

tel["t_pos"] = segundos(tel["date_y"])  # hora de la posición (x, y)
tel["t_car"] = segundos(tel["date_x"])  # hora de la velocidad
laps_of["t_ini"] = segundos(laps_of["date_start"])

rows = []
for vuelta in laps_of.sort_values(["driver_number", "lap_number"]).itertuples():
    g = tel[
        (tel["driver_number"] == vuelta.driver_number)
        & (tel["lap_number"] == vuelta.lap_number)
    ]
    p = g.drop_duplicates("t_pos").sort_values("t_pos")
    t, pos = p["t_pos"].values, p[["x", "y"]].values.astype(float)

    t_fin = vuelta.t_ini + vuelta.lap_duration
    inicio, d0 = instante_paso(
        t, pos, META, vuelta.t_ini - MARGEN_META, vuelta.t_ini + MARGEN_META)
    fin, d1 = instante_paso(
        t, pos, META, t_fin - MARGEN_META, t_fin + MARGEN_META)

    pasos, distancias = [inicio], [d0, d1]
    for x, y, _ in MARCADORES:
        paso, dist = instante_paso(t, pos, (x, y), inicio, fin)
        pasos.append(paso)
        distancias.append(dist)
    pasos.append(fin)

    if max(distancias) > DIST_MAX or min(np.diff(pasos)) <= 0:
        raise ValueError(
            f"Marcadores incorrectos: piloto {vuelta.driver_number}, "
            f"vuelta {vuelta.lap_number}, distancia {max(distancias):.0f}")

    tipos = ["Inicio"] + [m[2] for m in MARCADORES] + ["Fin"]
    sector = 1
    for i in range(12):
        t0, t1 = pasos[i], pasos[i + 1]
        dentro = g[(g["t_car"] >= t0) & (g["t_car"] <= t1)]
        rows.append({
            "driver_number": vuelta.driver_number,
            "lap_number": vuelta.lap_number,
            "sector": sector,
            "microsector": i + 1,
            "segment_time": t1 - t0,
            "avg_speed": dentro["speed"].mean(),
            "date_start": pd.Timestamp(t0, unit="s", tz="UTC").round("ms"),
            "date_end": pd.Timestamp(t1, unit="s", tz="UTC").round("ms"),
            "start_type": tipos[i],
            "end_type": tipos[i + 1],
        })
        if tipos[i + 1] == "Sector":
            sector += 1

micro = pd.DataFrame(rows)

# Ajuste: cada microsector se multiplica por (sector oficial / sector interpolado)
claves = ["driver_number", "lap_number"]
oficial = laps_of.melt(
    id_vars=claves,
    value_vars=[f"duration_sector_{s}" for s in (1, 2, 3)],
    var_name="sector",
    value_name="oficial",
)
oficial["sector"] = oficial["sector"].str[-1].astype(int)
ref = micro[claves + ["sector"]].merge(oficial, on=claves + ["sector"], how="left")
sin_ajuste = micro.groupby(claves + ["sector"])["segment_time"].transform("sum")
factor = ref["oficial"] / sin_ajuste
micro["segment_time"] = (micro["segment_time"] * factor).round(6)


def agregar(claves, nombre):
    return micro.groupby(claves, as_index=False).agg(**{
        nombre: ("segment_time", "sum"),
        "avg_speed": ("avg_speed", "mean"),
        "date_start": ("date_start", "min"),
        "date_end": ("date_end", "max"),
    }).round({nombre: 3})


sectores = agregar(["driver_number", "lap_number", "sector"], "sector_time")
vueltas = agregar(["driver_number", "lap_number"], "lap_time")

# Sector interpolado antes del ajuste, para poder validar la medición
sectores["sector_time_sin_ajuste"] = (
    sin_ajuste.groupby([micro[c] for c in claves + ["sector"]]).first().round(3).values
)

micro.to_csv("data/microsector_times_interp.csv", index=False)
sectores.to_csv("data/sector_times_interp.csv", index=False)
vueltas.to_csv("data/lap_times_reconstructed_interp.csv", index=False)

# Validación: error de la interpolación frente a los sectores oficiales
of = laps_of.set_index(claves)
sec = sectores.pivot(index=claves, columns="sector", values="sector_time_sin_ajuste")
print(f"{len(vueltas)} vueltas, {len(micro)} microsectores")
for s in (1, 2, 3):
    err = sec[s] - of[f"duration_sector_{s}"]
    print(f"Sector {s} sin ajustar: error medio {err.mean():+.3f} s, desviación {err.std():.3f} s")
print(f"Factor de ajuste: de {factor.min():.4f} a {factor.max():.4f}")

# Comprobación: tras el ajuste, las vueltas deben coincidir con las oficiales
dif = (vueltas.set_index(claves)["lap_time"] - of["lap_duration"]).abs().max()
if dif > 0.0015:
    raise ValueError(f"Las vueltas no coinciden con las oficiales (diferencia {dif:.4f} s)")
print(f"Diferencia máxima con la vuelta oficial: {dif:.4f} s")
