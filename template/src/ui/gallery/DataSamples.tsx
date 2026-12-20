import { Badge } from "../Badge";
import { Disclosure } from "../Disclosure";
import { Heading } from "../Heading";
import { List, ListItem } from "../List";
import { Stack } from "../Stack";
import { type TableColumn, Table } from "../Table";
import { Text } from "../Text";

interface Player {
  readonly id: string;
  readonly name: string;
  readonly game: string;
  readonly done: number;
  readonly online: boolean;
}

const players: readonly Player[] = [
  { id: "1", name: "Ada", game: "Puzzle Quest", done: 42, online: true },
  { id: "2", name: "Grace", game: "Sky Racer", done: 7, online: false },
];

const columns: readonly TableColumn<Player>[] = [
  { key: "name", header: "Player", cell: (p) => p.name },
  { key: "game", header: "Game", cell: (p) => p.game },
  {
    key: "status",
    header: "Status",
    cell: (p) =>
      p.online ? (
        <Badge variant="success" marker="dot">
          Online
        </Badge>
      ) : (
        <Badge marker="dot">Offline</Badge>
      ),
  },
  { key: "done", header: "Checks", cell: (p) => p.done, align: "end" },
];

const playerKey = (p: Player): string => p.id;

export function DataSamples() {
  return (
    <Stack gap="sm">
      <Heading id="data" level={2}>
        Table, List, Disclosure
      </Heading>
      <Table caption="Players" columns={columns} rows={players} rowKey={playerKey} />
      <Table
        caption="Players, caption for screen readers only"
        captionVisibility="hidden"
        columns={columns}
        rows={players}
        rowKey={playerKey}
        rowHeader="none"
      />
      <List label="Plain list">
        <ListItem>Plain items</ListItem>
        <ListItem>with no markers</ListItem>
      </List>
      <List as="ol" variant="marker" label="Steps">
        <ListItem>Open your game.</ListItem>
        <ListItem>Type the address.</ListItem>
      </List>
      <List variant="divided" gap="none" label="Rooms">
        <ListItem>Friday night room</ListItem>
        <ListItem>Weekend marathon</ListItem>
      </List>
      <Disclosure summary="More options">
        <Text>Folded content shows when the button is pressed.</Text>
      </Disclosure>
      <Disclosure summary="Open from the start" defaultOpen>
        <Text>This one starts open.</Text>
      </Disclosure>
    </Stack>
  );
}
