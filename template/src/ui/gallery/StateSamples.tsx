import { ErrorScreen } from "../ErrorScreen";
import { Heading } from "../Heading";
import { LoadView } from "../LoadView";
import { Stack } from "../Stack";
import { Text } from "../Text";
import { useLoad } from "../useLoad";

/** An answer that never comes, so its sample stays on its way. */
const never = (): Promise<readonly string[]> => Promise.race([]);
const closed = (): Promise<readonly string[]> => Promise.reject(new Error("The shop is closed."));
const none = (): Promise<readonly string[]> => Promise.resolve([]);
const some = (): Promise<readonly string[]> => Promise.resolve(["Lamp", "Rope"]);

function listed(orders: readonly string[]) {
  return <Text>{orders.join(", ")}</Text>;
}

/** What a page shows while it has nothing to show: every state of LoadView, and the screen of a page that threw. */
export function StateSamples() {
  const waiting = useLoad("waiting", never);
  const failed = useLoad("failed", closed);
  const empty = useLoad("empty", none);
  const ready = useLoad("ready", some);
  return (
    <Stack gap="sm">
      <Heading id="states" level={2}>
        LoadView, ErrorScreen
      </Heading>
      <LoadView load={waiting} what="orders">
        {listed}
      </LoadView>
      <LoadView load={failed} what="orders">
        {listed}
      </LoadView>
      <LoadView load={empty} what="orders" empty="No orders yet.">
        {listed}
      </LoadView>
      <LoadView load={ready} what="orders">
        {listed}
      </LoadView>
      <ErrorScreen level={2} />
    </Stack>
  );
}
