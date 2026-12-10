// Where the pointer is on a chart, in the chart's own units. Both hover scripts use
// this, so it is loaded before them.
// Takes the mouse event, the chart's <img> element and the chart's "coordmap" (which
// Shiny sends with the image); returns {x, y} on the chart's axes.

function pointerInChart(event, image, geometry) {
  var panel = geometry.panels[0];
  var box = image.getBoundingClientRect();

  // Step 1: the pointer's place inside the image, in the image's own pixels.
  var xInImage = (event.clientX - box.left) * geometry.dims.width / box.width;
  var yInImage = (event.clientY - box.top) * geometry.dims.height / box.height;

  // Step 2: how far across and how far down the plotting area that is, from 0 to 1.
  var across = (xInImage - panel.range.left) / (panel.range.right - panel.range.left);
  var down = (yInImage - panel.range.top) / (panel.range.bottom - panel.range.top);

  // Step 3: the axis values at that place.
  return {
    x: panel.domain.left + across * (panel.domain.right - panel.domain.left),
    y: panel.domain.top - down * (panel.domain.top - panel.domain.bottom)
  };
}
