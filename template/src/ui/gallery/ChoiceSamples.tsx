import { Checkbox } from "../Checkbox";
import { CheckboxGroup } from "../CheckboxGroup";
import type { ChoiceOption } from "../choices";
import { Fieldset } from "../Fieldset";
import { Heading } from "../Heading";
import { RadioGroup } from "../RadioGroup";
import { SegmentedControl } from "../SegmentedControl";
import { Slider } from "../Slider";
import { Stack } from "../Stack";
import { TextField } from "../TextField";

const games: readonly ChoiceOption[] = [
  { value: "puzzle", label: "Puzzle Quest" },
  { value: "racer", label: "Sky Racer" },
  { value: "retired", label: "Old Game (retired)", disabled: true },
];

const limits: readonly ChoiceOption[] = [
  { value: "any", label: "Any game" },
  { value: "list", label: "Only games from a list" },
];

const views: readonly ChoiceOption[] = [
  { value: "active", label: "Active" },
  { value: "closed", label: "Closed" },
];

const percent: Intl.NumberFormatOptions = { style: "unit", unit: "percent" };
const picked: readonly string[] = ["puzzle"];

export function ChoiceSamples() {
  return (
    <Stack gap="md">
      <Heading id="choices" level={2}>
        Checkbox, CheckboxGroup, RadioGroup, SegmentedControl, Slider, Fieldset
      </Heading>
      <Checkbox
        label="Keep a spoiler log"
        name="spoiler"
        description="Players can read it after the game."
      />
      <Checkbox label="Accept the rules" name="rules" defaultChecked required />
      <CheckboxGroup
        legend="Games players may pick"
        name="games"
        options={games}
        defaultValue={picked}
      />
      <RadioGroup
        legend="Which games"
        description="Players choose their own game in the lobby."
        name="limit"
        options={limits}
        defaultValue="any"
      />
      <SegmentedControl label="Which rooms" options={views} defaultValue="active" />
      <Slider
        label="Hint cost"
        name="hint-cost"
        min={0}
        max={100}
        step={5}
        defaultValue={10}
        format={percent}
      />
      <Fieldset legend="Locked options" description="The host locked these." disabled>
        <TextField label="Seed name" name="seed" defaultValue="Friday" />
        <Checkbox label="Race mode" name="race" />
      </Fieldset>
    </Stack>
  );
}
