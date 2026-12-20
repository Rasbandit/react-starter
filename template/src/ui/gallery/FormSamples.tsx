import { Heading } from "../Heading";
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
      <Heading level={2}>TextField, SelectField, Switch</Heading>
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
      <TextField label="Message" name="message" type="multiline" />
      <SelectField label="Plan" name="plan" placeholder="Choose a plan" options={plans} />
      <Switch label="Email me updates" name="updates" description="At most one a month." />
    </Stack>
  );
}
