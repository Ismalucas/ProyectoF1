library(tidyverse)
library(ggplot2)
library(factoextra)

# =========================
# Cargar datos
# =========================
micro <- read.csv("C:/Users/UNI/Desktop/Master/GitHub/ProyectoF1/data/microsector_times.csv")

sector <- read.csv("C:/Users/UNI/Desktop/Master/GitHub/ProyectoF1/data/sector_times.csv")

laps <- read.csv("C:/Users/UNI/Desktop/Master/GitHub/ProyectoF1/data/lap_times_reconstructed.csv")

drivers <- read.csv("C:/Users/UNI/Desktop/Master/GitHub/ProyectoF1/data/drivers.csv")

# =========================
# Mejor vuelta real
# =========================
best_real <- laps |> 
  group_by(driver_number) |>
  summarise(
    best_lap = min(lap_time),
    .groups = "drop"
  )

# =========================
# Vuelta ideal por microsectores
# =========================
ideal_micro <- micro |>
  group_by(
    driver_number,
    microsector
  ) |>
  summarise(
    best_micro = min(segment_time),
    .groups = "drop"
  ) |>
  group_by(driver_number) |>
  summarise(
    ideal_micro = sum(best_micro),
    .groups = "drop"
  )

# =========================
# Vuelta ideal por sectores
# =========================
ideal_sector <- sector |>
  group_by(
    driver_number,
    sector
  ) |>
  summarise(
    best_sector = min(sector_time),
    .groups = "drop"
  ) |>
  group_by(driver_number) |>
  summarise(
    ideal_sector = sum(best_sector),
    .groups = "drop"
  )

# =========================
# Tabla final
# =========================
potential <- best_real |>
  left_join(
    ideal_sector,
    by = "driver_number"
  ) |>
  left_join(
    ideal_micro,
    by = "driver_number"
  ) |>
  mutate(
    potential_sector =
      best_lap - ideal_sector,

    potential_micro =
      best_lap - ideal_micro,

    consistency_gap =
      ideal_sector - ideal_micro
  ) |>
  arrange(best_lap)

potential


# =========================
# Renombrado pilotos
# =========================
potential <- potential |> 
  left_join(
    drivers |> 
      select(
        driver_number,
        driver_name,
        driver_team
      ),
    by = "driver_number"
  ) |> 
  relocate(driver_name,driver_team)

micro <- micro |> 
  left_join(
    drivers |> 
      select(
        driver_number,
        driver_name,
        driver_team
      ),
    by = "driver_number"
  ) |> 
  relocate(driver_name,driver_team)

sector <- sector |> 
  left_join(
    drivers |> 
      select(
        driver_number,
        driver_name,
        driver_team
      ),
    by = "driver_number"
  ) |> 
  relocate(driver_name,driver_team)

laps <- laps |> 
  left_join(
    drivers |> 
      select(
        driver_number,
        driver_name,
        driver_team
      ),
    by = "driver_number"
  ) |> 
  relocate(driver_name,driver_team)

# =========================
# Gráfico 1: Potencial sectorial
# =========================
ggplot(
  potential,
  aes(
    reorder(
      driver_name,
      potential_sector
    ),
    potential_sector
  )
) +
  geom_col(fill = "steelblue") +
  coord_flip() +
  theme_minimal() +
  labs(
    x = "",
    y = "Segundos",
    title = "Potencial oculto por sectores"
  )

# =========================
# Gráfico 2: Potencial microsectorial
# =========================
ggplot(
  potential,
  aes(
    reorder(
      driver_name,
      potential_micro
    ),
    potential_micro
  )
) +
  geom_col(fill = "firebrick") +
  coord_flip() +
  theme_minimal() +
  labs(
    x = "",
    y = "Segundos",
    title = "Potencial oculto por microsectores"
  )

# =========================
# Gráfico 3: Consistencia
# =========================
ggplot(
  potential,
  aes(
    reorder(
      driver_name,
      consistency_gap
    ),
    consistency_gap
  )
) +
  geom_col(fill = "darkgreen") +
  coord_flip() +
  theme_minimal() +
  labs(
    x = "",
    y = "Segundos",
    title = "Diferencia entre vuelta ideal por sectores y por microsectores"
  )

view(potential)

## Exploratorio

# =========================
# Análisis 1. Distribución de tiempos por microsector
# =========================
ggplot(
  micro,
  aes(segment_time)
) +
  geom_histogram(
    bins = 40,
    fill = "steelblue"
  ) +
  theme_minimal()


# La distribución de los tiempos de microsector presenta una estructura multimodal
# claramente diferenciada. Se identifican varios grupos de duración correspondientes
# a distintas zonas del circuito. Este resultado sugiere que los microsectores poseen
# características intrínsecas heterogéneas y, por tanto, no deben compararse directamente
# entre sí mediante sus tiempos absolutos. Debido a esta heterogeneidad, los análisis
# multivariantes posteriores se realizarán sobre variables estandarizadas.


# =========================
# Análisis 2. Tiempo medio por microsector
# =========================

micro_mean <- micro %>%
  group_by(microsector) %>%
  summarise(
    mean_time = mean(segment_time),
    sd_time = sd(segment_time),
    .groups = "drop"
  ) %>%
  mutate(
    cv = sd_time / mean_time
  )

# -------------------------
# Tiempo medio
# -------------------------

ggplot(
  micro_mean,
  aes(
    x = factor(microsector),
    y = mean_time
  )
) +
  geom_col(
    fill = "darkgreen"
  ) +
  theme_minimal() +
  labs(
    x = "Microsector",
    y = "Tiempo medio (s)",
    title = "Tiempo medio por microsector"
  )

# -------------------------
# Desviación típica
# -------------------------

ggplot(
  micro_mean,
  aes(
    x = factor(microsector),
    y = sd_time
  )
) +
  geom_col(
    fill = "firebrick"
  ) +
  theme_minimal() +
  labs(
    x = "Microsector",
    y = "Desviación típica",
    title = "Variabilidad absoluta por microsector"
  )

# -------------------------
# Coeficiente de variación
# -------------------------

ggplot(
  micro_mean,
  aes(
    x = factor(microsector),
    y = cv
  )
) +
  geom_col(
    fill = "steelblue"
  ) +
  theme_minimal() +
  labs(
    x = "Microsector",
    y = "Coeficiente de variación",
    title = "Variabilidad relativa por microsector"
  )

# -------------------------
# Tabla resumen
# -------------------------

micro_mean %>%
  arrange(desc(cv))


# El análisis de la variabilidad relativa revela que los microsectores más largos del circuito
# (5, 8 y 11) presentan una elevada estabilidad entre vueltas y pilotos, con coeficientes de 
# variación inferiores al 3 %. Por el contrario, los microsectores 4, 9 y 10 muestran los mayores
# niveles de variabilidad relativa, superando el 6 %. Estos resultados sugieren que las diferencias
# de rendimiento entre pilotos se concentran principalmente en determinados tramos técnicos del circuito,
# mientras que las zonas de mayor duración presentan un comportamiento más homogéneo.


# =========================
# Análisis 3. Heatmap
# =========================
heat_data <- micro %>%
  group_by(
    driver_name,
    microsector
  ) %>%
  summarise(
    mean_time =
      mean(segment_time),
    .groups = "drop"
  )

heat_data_std <- heat_data %>%
  group_by(microsector) %>%
  mutate(
    z_score =
      (mean_time - mean(mean_time)) /
      sd(mean_time)
  ) %>%
  ungroup()

ggplot(
  heat_data_std,
  aes(
    factor(microsector),
    driver_name,
    fill = z_score
  )
) +
  geom_tile() +
  scale_fill_gradient2(
    low = "blue",
    mid = "white",
    high = "red",
    midpoint = 0
  ) +
  theme_minimal() +
  labs(
    x = "Microsector",
    y = "Piloto",
    fill = "Z-score"
  )


# Con el objetivo de identificar diferencias relativas entre pilotos, los tiempos medios de cada microsector
# fueron estandarizados mediante puntuaciones z dentro de cada microsector. De este modo, los valores negativos
# representan tiempos inferiores a la media del conjunto de pilotos, mientras que los valores positivos indican
# tiempos superiores a la media.

# El mapa de calor resultante revela patrones de rendimiento diferenciados entre pilotos que no eran visibles al
# analizar los tiempos absolutos. Mientras que el heatmap basado en tiempos medios estaba dominado por la estructura
# propia del circuito, la estandarización permite aislar el efecto del piloto y comparar directamente el 
# comportamiento relativo en cada zona.

# Se observan diferencias especialmente marcadas en los microsectores 4, 9 y 10, que ya habían sido identificados 
# previamente como los segmentos con mayor variabilidad relativa. En estas zonas aparecen contrastes más intensos 
# entre pilotos, lo que sugiere que constituyen puntos clave para explicar las diferencias de rendimiento observadas 
# durante la sesión.

# Por el contrario, los microsectores 5, 8 y 11 presentan patrones más homogéneos entre pilotos. A pesar de ser los 
# segmentos de mayor duración media, las diferencias relativas observadas son menores, indicando que estos tramos 
# contribuyen más al tiempo total de vuelta que a la discriminación entre estilos o niveles de rendimiento.

# Asimismo, el heatmap evidencia la existencia de perfiles de comportamiento diferenciados. Algunos pilotos muestran 
# un rendimiento consistentemente superior a la media en varios microsectores, mientras que otros presentan fortalezas 
# y debilidades localizadas en zonas concretas del circuito. Esta estructura sugiere la presencia de patrones 
# latentes de rendimiento que pueden ser estudiados mediante técnicas multivariantes como el Análisis de 
# Componentes Principales (PCA).

# En conjunto, estos resultados indican que las diferencias entre pilotos no se distribuyen uniformemente a lo largo 
# del circuito, sino que se concentran en determinados microsectores. Este hallazgo justifica la utilización de los 
# tiempos de microsector como variables de análisis en las etapas posteriores del estudio.


# =========================
# Análisis 4. Correlación entre microsectores
# =========================
micro_wide <- micro %>%
  select(
    driver_number,
    lap_number,
    microsector,
    segment_time
  ) %>%
  pivot_wider(
    names_from = microsector,
    values_from = segment_time
  )

cor_matrix <- cor(
  micro_wide %>%
    select(-driver_number,
           -lap_number)
)

corrplot::corrplot(
  cor_matrix,
  method = "color"
)

# Con el objetivo de estudiar las relaciones existentes entre los distintos microsectores, se construyó una 
# matriz de correlaciones utilizando los tiempos registrados en cada segmento del circuito.

# Los resultados muestran que la mayoría de las correlaciones presentan magnitudes reducidas o moderadas, 
# sin observarse bloques claramente definidos de variables altamente correlacionadas. Este comportamiento 
# indica que los distintos microsectores aportan información complementaria sobre el rendimiento de una vuelta 
# y que las diferencias observadas en una zona concreta del circuito no se trasladan necesariamente al resto de 
# segmentos.

# No obstante, se identifican algunas asociaciones positivas moderadas entre determinados pares de microsectores, 
# lo que sugiere la existencia de factores comunes relacionados con aspectos técnicos de la conducción o 
# características específicas del trazado. Asimismo, aparecen correlaciones negativas en algunos segmentos 
# consecutivos, lo que podría reflejar compromisos de rendimiento derivados de la trazada o de la gestión de la 
# velocidad entre distintas secciones del circuito.

# En conjunto, la matriz de correlaciones confirma que los tiempos de microsector contienen información parcialmente 
# redundante pero no completamente dependiente, justificando la aplicación de técnicas de reducción de dimensionalidad
# como el Análisis de Componentes Principales (PCA). Estas técnicas permitirán identificar patrones latentes de 
# rendimiento y resumir la información contenida en los doce microsectores mediante un número reducido de variables 
# sintéticas.


# =========================
# Análisis 6. Velocidad media por microsector
# =========================
speed_micro <- micro %>%
  group_by(
    microsector
  ) %>%
  summarise(
    avg_speed =
      mean(avg_speed)
  )

ggplot(
  speed_micro,
  aes(
    factor(microsector),
    avg_speed
  )
) +
  geom_col()


## PCA de vueltas

# =========================
# Matriz vuelta × microsector
# =========================
pca_data <- micro %>%
  select(
    driver_number,
    driver_name,
    driver_team,
    lap_number,
    microsector,
    segment_time
  ) %>%
  pivot_wider(
    names_from = microsector,
    values_from = segment_time,
    names_prefix = "MS"
  )

view(pca_data)

#Varibles numéricas
X <- pca_data %>%
  select(starts_with("MS"))
#Estandarización
X_scaled <- scale(X)


pca <- prcomp(
  X_scaled,
  center = TRUE,
  scale. = TRUE
)

summary(pca)

fviz_eig(
  pca,
  addlabels = TRUE
)


# ==============================================================================
# CONTINUACIÓN FASE 6: Interpretación de cargas (Loadings) y Biplot del PCA
# ==============================================================================
library(cluster) # Para análisis de silueta

# 1. Revisar matriz de cargas (rotación) de las primeras 4 componentes
round(pca$rotation[, 1:4], 3)

# 2. Gráfico de variables (Círculo de correlaciones) y contribución a PC1-PC2
fviz_pca_var(
  pca,
  col.var = "contrib",
  gradient.cols = c("#00AFBB", "#E7B800", "#FC4E07"),
  repel = TRUE,
  title = "Contribución de los Microsectores a PC1 y PC2"
)

# 3. Proyección de vueltas coloreadas por escudería o piloto (ej. Top 6 pilotos)
fviz_pca_ind(
  pca,
  geom.ind = "point",
  col.ind = pca_data$driver_team,
  addEllipses = TRUE,
  ellipse.type = "confidence",
  legend.title = "Escudería",
  title = "Mapa de vueltas en el espacio PCA por Escudería"
)

# ==============================================================================
# FASE 7: Clustering de estilos de vuelta (K-Means y Jerárquico)
# ==============================================================================

# Seleccionamos las componentes que acumulan ~75% de varianza (PC1 a PC6)
scores_pca <- pca$x[, 1:6]

# 1. Determinación del número óptimo de clústeres (Codo y Silueta)
fviz_nbclust(scores_pca, kmeans, method = "wss") +
  labs(title = "Método del Codo (WSS) sobre PC1-PC6")

fviz_nbclust(scores_pca, kmeans, method = "silhouette") +
  labs(title = "Anchura media de Silueta sobre PC1-PC6")

# 2. Ejecución de K-Means (ajustar 'centers' tras ver los gráficos, ej. k = 3)
set.seed(42)
km_fit <- kmeans(scores_pca, centers = 3, nstart = 50)

pca_data$cluster_km <- factor(km_fit$cluster)

# Visualización de los clústeres en el plano PC1-PC2
fviz_pca_ind(
  pca,
  geom.ind = "point",
  habillage = pca_data$cluster_km,
  addEllipses = TRUE,
  palette = "jco",
  title = "Clústeres K-Means de perfiles de vuelta"
)

# 3. Perfilado de los clústeres: ¿Qué caracteriza a cada grupo?
perfil_clusters <- pca_data %>%
  mutate(total_time = rowSums(across(starts_with("MS")))) %>%
  group_by(cluster_km) %>%
  summarise(
    n_vueltas = n(),
    tiempo_medio = mean(total_time),
    across(starts_with("MS"), mean),
    .groups = "drop"
  )

print(perfil_clusters)

# 4. Clustering Jerárquico (Método de Ward sobre distancia euclídea)
dist_mat <- dist(scores_pca, method = "euclidean")
hc_fit <- hclust(dist_mat, method = "ward.D2")

fviz_dend(
  hc_fit,
  k = 3,
  cex = 0.5,
  k_colors = "jco",
  show_labels = FALSE,
  main = "Dendrograma Jerárquico (Ward.D2)"
)

# Concordancia entre K-Means y Jerárquico
table(KMeans = km_fit$cluster, Jerarquico = cutree(hc_fit, k = 3))

# ==============================================================================
# INTERPRETACIÓN FASE 6: Análisis de Componentes Principales (PCA)
# ==============================================================================

# Con el objetivo de reducir la dimensionalidad de los doce microsectores y detectar patrones latentes
# de rendimiento en la sesión de clasificación, se aplicó un Análisis de Componentes Principales (PCA)
# sobre las variables estandarizadas correspondientes a las 140 vueltas competitivas registradas.

# Los resultados muestran que la varianza se distribuye de forma gradual entre las distintas dimensiones,
# sin observarse una única componente claramente dominante. Las dos primeras componentes principales explican
# conjuntamente el 33,59 % de la variabilidad total (19,96 % la primera y 13,63 % la segunda), siendo
# necesario retener seis componentes para superar el 75 % de varianza acumulada (76,29 %). Este patrón
# confirma que el rendimiento en el trazado de Mónaco no depende de un único factor global, sino de múltiples
# compromisos técnicos independientes a lo largo de la vuelta.

# El análisis de las cargas factoriales permite dotar de interpretación física a las primeras dimensiones.
# La primera componente está dominada por microsectores rápidos y de tracción continua como MS8 (0,493),
# MS3 (0,416) y MS1 (0,397), contrapuestos a tramos más lentos y sinuosos como MS9 (-0,249) y MS7 (-0,243).
# Por su parte, la segunda componente captura un compromiso de reglajes y paso por curva al enfrentar el
# rendimiento en MS10 (0,507) frente a MS11 (-0,494) y MS2 (-0,384). Asimismo, destaca el comportamiento de
# MS4, cuya variabilidad se concentra de forma casi ortogonal en la cuarta componente (0,734), confirmando
# su carácter específico y diferencial respecto al resto del circuito.

# En conjunto, el PCA confirma que la estructura de tiempos de microsector responde a combinaciones
# diferenciadas de eficiencia en tracción, velocidad sostenida y precisión en zonas técnicas, proporcionando
# una base sintética adecuada para abordar el agrupamiento de perfiles de vuelta.


# ==============================================================================
# INTERPRETACIÓN FASE 7: Clustering de perfiles de vuelta
# ==============================================================================

# A partir de las puntuaciones factoriales de las seis primeras componentes principales (PC1-PC6), se
# aplicaron técnicas de aprendizaje no supervisado mediante los algoritmos K-Means y clustering jerárquico
# con el método de Ward, con el propósito de identificar tipologías o estilos de vuelta diferenciados.

# La evaluación de la calidad del agrupamiento mediante el método del codo y el índice de silueta arroja
# valores de cohesión moderados-bajos (anchura media de silueta en torno a 0,11-0,15 para todo el rango
# evaluado). Este resultado indica que las vueltas de clasificación no se organizan en grupos discretos
# estrictamente separados, sino que conforman un continuo de rendimiento en el que existen transiciones
# graduales entre distintos patrones de ejecución.

# No obstante, al segmentar la muestra en tres clústeres, se identifican perfiles claramente diferenciados
# con elevada concordancia entre K-Means y el método jerárquico. El segundo clúster agrupa las vueltas de
# menor ritmo competitivo (tiempo medio de 74,2 s), penalizadas principalmente en los tramos largos de la
# primera componente. Por el contrario, los clústeres primero y tercero presentan exactamente el mismo
# tiempo medio de vuelta (72,7 s), pero se separan en la segunda dimensión al alcanzar dicho rendimiento
# por vías distintas: mientras el tercer grupo destaca por un primer microsector notablemente más rápido
# (4,99 s frente a 5,19 s), el primero compensa esa diferencia en el segundo microsector (5,49 s frente a 5,70 s).

# En conclusión, el análisis de clústeres demuestra que un mismo nivel de rendimiento global en clasificación
# puede alcanzarse mediante estrategias de ejecución y compromisos de trazada alternativos entre microsectores
# consecutivos, reflejando distintas formas de gestionar el límite del monoplaza en un circuito urbano.

# ==============================================================================
# FASE 8: Regresión LASSO (Identificación de microsectores determinantes del crono)
# ==============================================================================
library(glmnet)

# Preparamos matriz de predictores estandarizados y variable respuesta (lap_time)
df_model <- pca_data %>%
  mutate(lap_time = rowSums(across(starts_with("MS"))))

X_lasso <- scale(as.matrix(df_model %>% select(starts_with("MS"))))
y_lasso <- df_model$lap_time

# Validación cruzada (10-fold) para seleccionar lambda óptimo
set.seed(42)
cv_lasso <- cv.glmnet(
  x = X_lasso,
  y = y_lasso,
  alpha = 1,          # alpha = 1 -> Penalización L1 (LASSO)
  standardize = FALSE # Ya hemos estandarizado manualmente
)

# Gráfico de evolución del MSE según log(lambda)
plot(cv_lasso)
title("Validación Cruzada LASSO (MSE vs Lambda)", line = 2.5)

# Coeficientes estandarizados en lambda.1se (modelo más parsimonioso) y lambda.min
coef_1se <- coef(cv_lasso, s = "lambda.1se")
coef_min <- coef(cv_lasso, s = "lambda.min")

lasso_summary <- data.frame(
  Variable = rownames(coef_1se),
  Coef_1se = as.numeric(coef_1se),
  Coef_min = as.numeric(coef_min)
) %>%
  filter(Variable != "(Intercept)") %>%
  arrange(desc(abs(Coef_1se)))

print(lasso_summary)

# ==============================================================================
# FASE 9: Modelo Mixto Multinivel (Descomposición de varianza: Piloto vs Tramo)
# ==============================================================================
library(lme4)

# Estandarizamos segment_time dentro de cada microsector (Z-score por tramo)
# para garantizar homocedasticidad entre microsectores largos y cortos
micro_mixed <- micro %>%
  group_by(microsector) %>%
  mutate(z_time = as.numeric(scale(segment_time))) %>%
  ungroup() %>%
  mutate(
    driver_name = factor(driver_name),
    microsector = factor(microsector)
  )

# Ajuste del modelo mixto con efectos aleatorios cruzados:
# - (1 | driver_name): rendimiento global del piloto/monoplaza
# - (1 | driver_name:microsector): afinidad específica piloto-tramo
modelo_mixto <- lmer(
  z_time ~ 1 + (1 | driver_name) + (1 | driver_name:microsector),
  data = micro_mixed,
  REML = TRUE
)

summary(modelo_mixto)

# Cálculo del ICC (Coeficiente de Correlación Intraclase) / Descomposición de varianza
vc <- as.data.frame(VarCorr(modelo_mixto))
vc$pct_varianza <- round(vc$vcov / sum(vc$vcov) * 100, 2)
print(vc[, c("grp", "vcov", "sdcor", "pct_varianza")])

# Extracción de efectos aleatorios por piloto (BLUPs: mejores estimadores lineales insesgados)
ranef_pilotos <- ranef(modelo_mixto)$driver_name %>%
  rownames_to_column("driver_name") %>%
  rename(efecto_piloto = `(Intercept)`) %>%
  arrange(efecto_piloto) # Valores más negativos = más rápido que la media

print(ranef_pilotos)

# ==============================================================================
# INTERPRETACIÓN FASE 8: Regresión LASSO
# ==============================================================================

# Con el propósito de evaluar la contribución relativa de cada microsector al tiempo total de vuelta y
# detectar posibles variables redundantes, se ajustó un modelo de regresión penalizada LASSO mediante
# validación cruzada de diez pliegues sobre los doce microsectores previamente estandarizados.

# El gráfico de validación cruzada muestra que el error cuadrático medio (MSE) desciende de forma
# monotónica a medida que disminuye la penalización lambda, alcanzando su valor mínimo prácticamente
# nulo cuando se mantienen las doce variables en el modelo (tanto para lambda.min como para lambda.1se).
# Este comportamiento responde a la naturaleza aditiva exacta del tiempo de vuelta respecto a los doce
# segmentos que la componen, confirmando que ningún microsector resulta prescindible sin pérdida de
# capacidad explicativa sobre el crono final.

# Al analizar la magnitud de los coeficientes estandarizados retenidos, se observa una clara jerarquía
# en la aportación a la varianza total de la vuelta. Los microsectores de mayor duración y exigencia
# sostenida encabezan el ranking de importancia, destacando MS11 (0,257), MS8 (0,254), MS5 (0,227) y
# MS3 (0,226), seguidos por un bloque intermedio formado por MS7 (0,224), MS6 (0,220) y MS1 (0,211). Por
# el contrario, los tramos más cortos y técnicos como MS4 (0,189), MS10 (0,176), MS12 (0,173), MS2 (0,165)
# y MS9 (0,163) presentan pesos estandarizados menores debido a su menor dispersión absoluta en segundos.

# En conjunto, la regresión LASSO complementa los hallazgos del análisis exploratorio al diferenciar dos
# dimensiones del rendimiento: mientras que los microsectores cortos y variables (MS4, MS9, MS10) actúan
# como zonas críticas de discriminación relativa entre pilotos, son los microsectores largos (MS11, MS8,
# MS5) los que concentran el mayor peso estructural sobre la variabilidad total del tiempo por vuelta.


# ==============================================================================
# INTERPRETACIÓN FASE 9: Modelo Mixto Multinivel
# ==============================================================================

# Con el objetivo de descomponer la variabilidad del rendimiento y aislar el efecto propio del piloto
# frente a su especialización en zonas concretas del trazado, se estimó un modelo lineal mixto mediante
# máxima verosimilitud restringida (REML) sobre los 1.680 registros de microsector estandarizados (Z-score).
# El modelo incorpora efectos aleatorios cruzados para el piloto y para la interacción entre piloto y
# microsector.

# La descomposición de la varianza revela que la mayor parte de la dispersión observada corresponde al
# componente residual entre vueltas de un mismo piloto dentro de un mismo microsector (94,77 % de la
# varianza total), lo cual refleja el peso dominante de la evolución de la pista, el estado de los
# neumáticos y el tráfico propio de las distintas rondas de clasificación (Q1, Q2 y Q3). No obstante, los
# efectos estructurales asociados al binomio piloto-monoplaza resultan claramente identificables: la
# interacción específica entre piloto y microsector explica el 3,04 % de la varianza total (DE = 0,174),
# superando incluso al efecto principal transversal del piloto a lo largo de todo el circuito, que representa
# el 2,19 % (DE = 0,148).

# Este resultado confirma desde una perspectiva inferencial lo observado en el análisis multivariante:
# las diferencias competitivas en Mónaco no se deben únicamente a un ritmo homogéneo superior en toda la
# vuelta, sino en mayor medida a ventajas específicas localizadas en determinados microsectores según las
# características aerodinámicas y mecánicas de cada monoplaza. Asimismo, la extracción de los efectos
# aleatorios individuales (BLUPs) permite establecer una clasificación limpia del rendimiento medio ajustado
# por tramo, liderada por Verstappen (-0,219), Alonso (-0,179) y Leclerc (-0,155), quienes presentan los
# tiempos estandarizados más competitivos de toda la parrilla, frente a Sargeant (+0,216) y Zhou (+0,148)
# en el extremo opuesto.


# ==============================================================================
# CONCLUSIONES GENERALES DEL PROYECTO
# ==============================================================================

# El estudio estadístico de la sesión de clasificación del Gran Premio de Mónaco 2023 permite concluir que
# el rendimiento por vuelta en un circuito urbano de alta exigencia técnica responde a una estructura
# multidimensional en la que coexisten dos mecanismos complementarios. Por un lado, los microsectores de
# mayor duración (MS5, MS8 y MS11) sostienen el grueso del tiempo total y explican la mayor proporción de
# la varianza global del crono en la regresión LASSO, manteniendo una elevada estabilidad relativa. Por
# otro lado, los microsectores cortos y técnicos (MS4, MS9 y MS10) concentran la mayor variabilidad relativa
# y actúan como factores determinantes para diferenciar estilos de conducción y comprometer el límite del
# monoplaza.

# Asimismo, la combinación de técnicas no supervisadas (PCA y clustering) y modelización jerárquica demuestra
# que un mismo nivel de competitividad puede alcanzarse mediante compromisos distintos entre sectores
# consecutivos, y que la ventaja específica de cada piloto en tramos concretos del trazado posee mayor peso
# explicativo que su efecto medio uniforme a lo largo del circuito.