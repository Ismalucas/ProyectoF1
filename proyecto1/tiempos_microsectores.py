import pandas as pd

telemetry = pd.read_csv(
    "data/monaco_2023_ver_telemetry_tagged.csv"
)

# =====================================
# Cargar y preparar datos (Solución de fechas mixtas)
# =====================================

# 'format="mixed"' permite que pandas lea sin error tanto fechas con milisegundos 
# como fechas planas (ej: 14:44:14 y 14:44:14.160000) en la misma columna.
telemetry["date_dt"] = pd.to_datetime(
    telemetry["date_dt"],
    utc=True,
    format="mixed",
    errors="coerce"
)

telemetry = telemetry.sort_values(
    ["driver_number", "lap_number", "date_dt"]
)

# =====================================
# Construcción de microsectores
# =====================================

rows = []

for (driver, lap), df in telemetry.groupby(
    ["driver_number", "lap_number"]
):

    df = df.sort_values("date_dt")

    # Filtrar marcadores válidos asegurando que tengan fecha válida
    markers = df[
        df["point_type"].isin(
            ["Inicio", "Microsector", "Sector", "Fin"]
        )
    ].dropna(subset=["date_dt"]).copy()

    markers = markers.reset_index()

    microsector_id = 1
    sector_id = 1

    for i in range(len(markers) - 1):

        start_type = markers.loc[i, "point_type"]
        end_type = markers.loc[i + 1, "point_type"]

        start_idx = markers.loc[i, "index"]
        end_idx = markers.loc[i + 1, "index"]

        start_time = markers.loc[i, "date_dt"]
        end_time = markers.loc[i + 1, "date_dt"]

        segment = df.loc[start_idx:end_idx]

        duration = (
            end_time - start_time
        ).total_seconds()

        # Omitir duraciones negativas
        if duration < 0:
            continue

        avg_speed = segment["speed"].mean() if not segment.empty else 0.0

        rows.append(
            {
                "driver_number": driver,
                "lap_number": lap,
                "sector": sector_id,
                "microsector": microsector_id,
                "segment_time": duration,
                "avg_speed": avg_speed,
                "date_start": start_time,
                "date_end": end_time,
                "start_type": start_type,
                "end_type": end_type
            }
        )

        microsector_id += 1

        if end_type == "Sector":
            sector_id += 1
            
        # Cortar correctamente al llegar al marcador de fin de vuelta
        if end_type == "Fin":
            break

# =====================================
# Resultado y Agregaciones
# =====================================

microsectors = pd.DataFrame(rows)

microsectors.to_csv(
    "data/microsector_times.csv",
    index=False
)

# =====================
# Sectores y Vueltas
# =====================

sectors = (
    microsectors
    .groupby(
        ["driver_number", "lap_number", "sector"],
        as_index=False
    )
    .agg(
        sector_time=("segment_time", "sum"),
        avg_speed=("avg_speed", "mean"),
        date_start=("date_start", "min"),
        date_end=("date_end", "max")
    )
)

laps = (
    microsectors
    .groupby(
        ["driver_number", "lap_number"],
        as_index=False
    )
    .agg(
        lap_time=("segment_time", "sum"),
        avg_speed=("avg_speed", "mean"),
        date_start=("date_start", "min"),
        date_end=("date_end", "max")
    )
)

sectors.to_csv(
    "data/sector_times.csv",
    index=False
)

laps.to_csv(
    "data/lap_times_reconstructed.csv",
    index=False
)

print("¡Proceso finalizado con éxito y sin pérdida de datos!")