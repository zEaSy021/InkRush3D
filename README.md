# Ink Rush 3D

![Ink Rush en ASCII. Nova Noir corre por Distrito 07 al atardecer](docs/ink-rush.gif)

Corre con Nova Noir por Distrito 07, esquiva las sierras de Forja Solar y atraviesa Mar de Nubes en vuelo. Cada portal cambia el recorrido y la música. Las monedas de cada carrera sirven para mejorar los potenciadores y combinar peinados, chaquetas, pantalones y zapatillas.

![Los cinco conjuntos de Nova Noir](docs/Conjuntos.png)

## Jugar desde el código fuente

1. Descarga el [ZIP de la rama principal](https://github.com/zEaSy021/InkRush3D/archive/refs/heads/main.zip) y descomprímelo, o clona el repositorio.
2. En [Godot](https://godotengine.org/download/), selecciona **Importar** y abre **project.godot** en la raíz.
3. Espera a que termine la importación y pulsa **F5**. En la portada, pulsa **Intro** para correr.

Probado en Windows con Godot 4.8 y el renderizador Compatibility. El juego incluye el modelo GLB y la música. Solo necesitas Blender para editar el [modelo fuente](source/NovaNoir.blend).

| Acción | Teclas |
| --- | --- |
| Cambiar de carril | ← / → o A / D |
| Saltar o aletear | Espacio, ↑ o W |
| Deslizarse o bajar de un salto | ↓ o S |
| Pausar o continuar | P |
| Abrir la tienda desde la portada o al perder | T |
| Cambiar de pestaña y elegir una opción | ← / → y ↑ / ↓ |
| Comprar o equipar | Intro |
| Girar el modelo en la tienda | V |
| Volver desde la tienda o la pausa | Esc |
| Silenciar o cambiar a pantalla completa | M o F11 |

## Durante la carrera

| Distrito 07 | Moto turbo |
| --- | --- |
| ![Carrera de tres carriles](docs/Carrera3D.png) | ![Moto turbo en acción](docs/Moto.png) |

El escudo absorbe golpes, el imán atrae monedas y el multiplicador duplica su valor. La moto permite atravesar obstáculos durante 5 a 7 segundos según el nivel. El progreso se guarda localmente en la carpeta de usuario de Godot.

![Combinación de prendas en la tienda](docs/Tienda.png)

## Licencias

El [código se distribuye bajo MIT](LICENSE). Nova Noir adapta [Low Poly Goth Elf de Vault Models](https://sketchfab.com/3d-models/low-poly-goth-elf-afee558d184d4b97b3ac5dadf1dc2d24), con cambios de malla, esqueleto, animación y vestuario. El modelo se comparte bajo [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Consulta los [créditos y condiciones de los recursos](CREDITS.md).
