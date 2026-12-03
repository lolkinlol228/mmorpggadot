# Деревья и декорации

Замена из коммита 1af2c98 отменена после проверки в игре. В игре используются исходные пиксельные спрайты, соответствующие персонажам и постройкам. Генерированный атлас и отдельный дуб удалены из проекта. Ниже оставлено описание отклонённого варианта для истории решения.

Спрайты созданы встроенным imagegen. Исходный атлас сохранён в `assets/custom/forest_source.png`. Ячейки атласа идут слева направо, сверху вниз. Сосна, берёза, дуб, камни, ягодный куст, пень.

Промпт для воспроизведения направления

Original top-down 2.5D pixel-art RPG sprite atlas, 3 columns by 2 rows, six separated objects on true transparent alpha. Tall layered pine with visible trunk and roots, white-trunk birch with clustered canopy, broad old oak, three mossy faceted slate boulders, rounded berry bush, cut stump with elliptical top and rings. Camera looking down at approximately 40 degrees. Upper-left warm lighting, cool deep shadows underneath foliage, visible top and side planes, dimensional rounded forms. Crisp square pixels, underlying 64x96 tree and 48x32 decoration scale. Ground objects at bottom center, generous transparent margins. No grid, labels, background environment or watermark. Consistent lighting and pixel density.

Атлас разделён на спрайты и приведён к прежним размерам без изменения карты и коллизий. Для декоративных сосен используются три существующих размера. Дуб подключён отдельной текстурой в `nodes_layer.gd`. Пни срубленных деревьев используют новый рисунок пня. Существующий слой теней и сортировка по Y сохранены.

Референсы композиции окружения изучены на странице Heartwood Online в Steam и скриншотах леса. Из игры не извлекались текстуры.

Требует дальнейшей работы

Обычный куст и ягодный куст пока используют один рисунок. Руда, постройки, ограды и почва не входят в эту замену. Для новых тиров ресурсов пока остаются цветовые варианты спрайтов.
