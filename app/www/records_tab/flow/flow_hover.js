// The note that follows the pointer on the "what the records hold" chart: the block or
// ribbon under the pointer and its figures. Worked out here, in the browser, so nothing
// is sent to the server while the pointer moves. The server sends the shapes (the
// "flow_shapes" message) and Shiny sends the chart's geometry with the image.

$(function () {
  var shapes = null;     // {left, right, label_room, blocks: {...}, ribbons: {...}}
  var geometry = null;   // the chart's coordmap

  var tip = document.getElementById("flow_tip");

  function hideTip() {
    tip.style.display = "none";
  }

  // A column of the server's table.
  function column(table, name) {
    return table && table[name] !== undefined ? [].concat(table[name]) : [];
  }

  Shiny.addCustomMessageHandler("flow_shapes", function (message) {
    shapes = message;
    hideTip();
  });

  // The geometry arrives each time the chart is redrawn.
  $(document).on("shiny:value", function (event) {
    if (event.name === "flow") {
      geometry = event.value ? event.value.coordmap : null;
      hideTip();
    }
  });

  // The block the pointer is over or beside, as {title, text}, or null.
  function blockUnder(place) {
    var side = place.x <= shapes.left ? 1 : place.x >= shapes.right ? 2 : 0;
    if (!side) return null;

    var sides = column(shapes.blocks, "side");
    var middles = column(shapes.blocks, "middle");
    var sizes = column(shapes.blocks, "systems");
    var nearest = -1;

    for (var i = 0; i < sides.length; i++) {
      var away = Math.abs(place.y - middles[i]);
      var reach = Math.max(sizes[i], shapes.label_room) / 2;
      if (sides[i] === side && away <= reach && (nearest < 0 || away < Math.abs(place.y - middles[nearest]))) {
        nearest = i;
      }
    }
    if (nearest < 0) return null;
    return { title: column(shapes.blocks, "title")[nearest], text: column(shapes.blocks, "text")[nearest] };
  }

  // The ribbon the pointer is over, as {title, text}, or null.
  function ribbonUnder(place) {
    var t = (place.x - shapes.left) / (shapes.right - shapes.left);
    if (t <= 0 || t >= 1) return null;
    var eased = 3 * t * t - 2 * t * t * t;

    var fromTops = column(shapes.ribbons, "from_top");
    var toTops = column(shapes.ribbons, "to_top");
    var sizes = column(shapes.ribbons, "systems");

    // From the last ribbon to the first: where ribbons cross, the chart draws the later
    // one on top, and that is the one the note describes and a click chooses.
    for (var i = fromTops.length - 1; i >= 0; i--) {
      var top = fromTops[i] + (toTops[i] - fromTops[i]) * eased;
      if (place.y <= top && place.y >= top - sizes[i]) {
        return { title: column(shapes.ribbons, "title")[i], text: column(shapes.ribbons, "text")[i] };
      }
    }
    return null;
  }

  $(document).on("mousemove", ".flowwrap", function (event) {
    var image = document.querySelector("#flow img");
    if (!shapes || !geometry || !image) return;

    // The pointer's place in the chart's own units (pointerInChart() is in
    // chart_pointer.js): x runs across the two columns, the left one at 1 and the right
    // at 2, and y counts systems up the chart.
    var place = pointerInChart(event, image, geometry);
    var block = blockUnder(place);
    var ribbon = block ? null : ribbonUnder(place);
    var under = block || ribbon;

    // The pointer shows a hand only over a ribbon, the one thing a click chooses.
    image.style.cursor = ribbon ? "pointer" : "default";
    if (!under) {
      hideTip();
      return;
    }

    tip.querySelector(".tip-title").textContent = under.title;
    tip.querySelector(".tip-text").textContent = under.text;
    tip.style.display = "block";

    // Beside the pointer, and on its other side where it would run off the chart.
    var wrap = this.getBoundingClientRect();
    var left = event.clientX - wrap.left + 14;
    if (left + tip.offsetWidth > wrap.width) left = event.clientX - wrap.left - tip.offsetWidth - 14;
    tip.style.left = Math.max(0, left) + "px";
    tip.style.top = (event.clientY - wrap.top + 16) + "px";
  });

  $(document).on("mouseleave", ".flowwrap", hideTip);
});
