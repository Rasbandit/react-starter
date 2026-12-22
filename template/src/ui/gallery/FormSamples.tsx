import { useState } from "react";
import { Autocomplete } from "../Autocomplete";
import { FileField } from "../FileField";
import { Heading } from "../Heading";
import { NumberField } from "../NumberField";
import { type SelectOption, SelectField } from "../SelectField";
import { Stack } from "../Stack";
import { Switch } from "../Switch";
import { TextField } from "../TextField";

const plans: readonly SelectOption[] = [
  { value: "starter", label: "Starter" },
  { value: "team", label: "Team" },
];

export function FormSamples() {
  return (
    <Stack gap="md">
      <Heading id="forms" level={2}>
        TextField, NumberField, SelectField, Autocomplete, FileField, Switch
      </Heading>
      <TextField
        label="Name"
        name="name"
        autoComplete="name"
        description="As it should appear on the invoice."
      />
      <TextField
        label="Email"
        name="email"
        type="email"
        required
        error="This address is already registered."
      />
      <TextField label="Password" name="password" type="password" autoComplete="current-password" />
      <TextField
        label="Search games"
        labelVisibility="hidden"
        name="query"
        type="search"
        placeholder="Search by name"
      />
      <TextField label="Message" name="message" type="multiline" maxLength={2000} />
      <TextField label="Room code" name="code" disabled defaultValue="K7Q2" />
      <TextField label="Invite code" name="invite" autoCapitalize="characters" spellCheck={false} />
      <OtherFields />
      <SuggestionFields />
    </Stack>
  );
}

/** The fields that take something other than text. */
function OtherFields() {
  return (
    <>
      <NumberField label="Players" name="players" min={1} max={99} defaultValue={2} />
      <SelectField label="Plan" name="plan" placeholder="Choose a plan" options={plans} />
      <SelectField
        label="Plan for seat 2"
        labelVisibility="hidden"
        name="seat-plan"
        placeholder="Choose a plan"
        options={plans}
      />
      <FileField label="Settings file" name="settings" accept=".yaml,.yml" />
      <FileField
        label="Game files"
        name="game-files"
        select="many"
        dropHint="Drop game files here, or"
        browseLabel="Choose files"
        description="Each file adds one game to the room."
      />
      <Switch label="Email me updates" name="updates" description="At most one a month." />
    </>
  );
}

const items: readonly string[] = ["Iron Sword", "Iron Shield", "Lantern", "Rope"];

/** Autocomplete: empty, filled with free text, invalid and disabled. */
function SuggestionFields() {
  const [item, setItem] = useState("");
  const [extra, setExtra] = useState("Rubber duck");
  return (
    <>
      <Autocomplete
        label="Starting item"
        name="starting-item"
        options={items}
        value={item}
        onValueChange={setItem}
        placeholder="Type to search"
        description="Pick a suggestion or type your own."
      />
      <Autocomplete
        label="Banned item"
        name="banned-item"
        options={items}
        value={extra}
        onValueChange={setExtra}
        error="That item is not in the catalog."
        required
      />
      <Autocomplete
        label="Locked item"
        name="locked-item"
        options={items}
        value="Lantern"
        onValueChange={setItem}
        disabled
      />
    </>
  );
}
