import type { ReactNode } from "react";
import type { LabelVisibility } from "./scale";
import "./table.css";

/** One column of a Table: its header and how a row fills its cell. */
export interface TableColumn<Row> {
  /** Unique within the table. */
  readonly key: string;
  readonly header: string;
  readonly cell: (row: Row) => ReactNode;
  /** "end" for numbers and actions, so digits and buttons line up. */
  readonly align?: "start" | "end";
}

interface TableProps<Row> {
  /** The caption names the table for everyone; "hidden" reads it to screen readers only (a heading already says it). */
  readonly caption: string;
  readonly captionVisibility?: LabelVisibility;
  readonly columns: readonly TableColumn<Row>[];
  readonly rows: readonly Row[];
  /** A stable, unique key for each row (its id). */
  readonly rowKey: (row: Row) => string;
  /** A cell of the first column is the row's header: screen readers read it with each cell of its row. */
  readonly rowHeader?: "none" | "first";
}

/** One row: a cell per column, the first a row header unless rowHeader is "none". */
function TableRow<Row>({
  row,
  columns,
  rowHeader,
}: {
  readonly row: Row;
  readonly columns: readonly TableColumn<Row>[];
  readonly rowHeader: "none" | "first";
}) {
  return (
    <tr data-ui="table-row">
      {columns.map((column, i) =>
        i === 0 && rowHeader === "first" ? (
          <th
            data-ui="table-cell"
            data-align={column.align ?? "start"}
            key={column.key}
            scope="row"
          >
            {column.cell(row)}
          </th>
        ) : (
          <td data-ui="table-cell" data-align={column.align ?? "start"} key={column.key}>
            {column.cell(row)}
          </td>
        ),
      )}
    </tr>
  );
}

/** Rows of data in columns, with a caption. It scrolls sideways on a narrow screen instead of squeezing. */
export function Table<Row>({
  caption,
  captionVisibility = "visible",
  columns,
  rows,
  rowKey,
  rowHeader = "first",
}: TableProps<Row>) {
  return (
    <div data-ui="table-scroll">
      <table data-ui="table">
        <caption data-ui="table-caption" data-visibility={captionVisibility}>
          {caption}
        </caption>
        <thead>
          <tr data-ui="table-row">
            {columns.map((column) => (
              <th
                data-ui="table-header"
                data-align={column.align ?? "start"}
                key={column.key}
                scope="col"
              >
                {column.header}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <TableRow key={rowKey(row)} row={row} columns={columns} rowHeader={rowHeader} />
          ))}
        </tbody>
      </table>
    </div>
  );
}
