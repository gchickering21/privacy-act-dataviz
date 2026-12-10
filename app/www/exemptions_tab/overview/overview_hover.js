// Hover band and click for the overview chart. The band over the department row under
// the pointer is moved here, in the browser; a click on a row sends the server that
// department's name. The server sends the rows (the "overview_rows" message) and Shiny
// sends the chart's geometry with the image.

$(function () {
  var rows = null;       // {department: [...], figures: [...], opens: [...]}, bottom row first
  var geometry = null;   // the chart's coordmap

  var band = document.getElementById("overview_band");

  function hideBand() {
    band.style.display = "none";
  }

  // The rows arrive whenever the recipient changes.
  Shiny.addCustomMessageHandler("overview_rows", function (message) {
    rows = message;
    hideBand();
  });

  // The geometry arrives each time the chart is redrawn.
  $(document).on("shiny:value", function (event) {
    if (event.name === "overview") {
      geometry = event.value.coordmap;
      hideBand();
    }
  });

  // Which row the pointer is over, and where that row sits on the page.
  function rowUnder(event, image) {
    // The row is the pointer's place on the y-axis, to the nearest whole number
    // (pointerInChart() is in chart_pointer.js).
    var row = Math.round(pointerInChart(event, image, geometry).y);

    // Where that row's band goes on the page.
    var panel = geometry.panels[0];
    var box = image.getBoundingClientRect();
    var pagePerImagePixel = box.height / geometry.dims.height;
    var rowHeight = (panel.range.bottom - panel.range.top) / (panel.domain.top - panel.domain.bottom);
    var rowTop = panel.range.top + (panel.domain.top - row - 0.5) * rowHeight;

    return {
      row: row,
      top: image.offsetTop + rowTop * pagePerImagePixel,
      height: rowHeight * pagePerImagePixel
    };
  }

  // The row under the pointer if it is a department that opens, with its place in
  // `rows` as `index`; null over the reference row, off the rows, over a department
  // with no systems, or before the chart has arrived.
  function openableRowUnder(event) {
    var image = document.querySelector("#overview img");
    if (!rows || !geometry || !image) return null;

    var under = rowUnder(event, image);
    under.index = under.row - 1;
    var opens = under.index >= 0 && under.index < rows.department.length && rows.opens[under.index];
    return opens ? under : null;
  }

  $(document).on("mousemove", ".plotwrap", function (event) {
    var under = openableRowUnder(event);

    // The pointer shows a hand only over a row that opens.
    this.style.cursor = under ? "pointer" : "default";
    if (!under) {
      hideBand();
      return;
    }

    band.querySelector(".rowband-figures").textContent = rows.figures[under.index];
    band.querySelector(".rowband-action").textContent = "Open " + rows.department[under.index] + " ›";
    band.style.top = under.top + "px";
    band.style.height = under.height + "px";
    band.style.display = "flex";
  });

  $(document).on("mouseleave", ".plotwrap", hideBand);

  // A click anywhere on a row that opens, including on the department's name, tells the
  // server which department to open.
  $(document).on("click", ".plotwrap", function (event) {
    var under = openableRowUnder(event);
    if (under) {
      Shiny.setInputValue("overview_open", rows.department[under.index], { priority: "event" });
    }
  });
});
