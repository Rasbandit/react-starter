import { Form } from "../Form";
import { Heading } from "../Heading";
import { notify } from "../notify";
import { Stack } from "../Stack";
import { TextField } from "../TextField";

function add(): void {
  notify("Order added");
}

/** A Form around its fields, with the server's answer to the last try. */
export function SubmitSamples() {
  return (
    <Stack>
      <Heading level={2}>Form</Heading>
      <Form label="New order" submitLabel="Add order" onSubmit={add} error="That item is sold out.">
        <TextField label="Item" name="item" required />
      </Form>
    </Stack>
  );
}
