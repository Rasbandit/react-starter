import { Heading } from "../Heading";
import { Section } from "../Section";
import { Text } from "../Text";
import { ActionSamples } from "./ActionSamples";
import { FormSamples } from "./FormSamples";
import { SurfaceSamples } from "./SurfaceSamples";
import { TypeSamples } from "./TypeSamples";

/**
 * Every ui component with every variant, on one page (gallery.html). A new component or variant lands in one of these
 * sample groups in the same change (`just ui-check` fails otherwise). Design choices are made by looking at this page.
 */
export function Gallery() {
  return (
    <Section label="Gallery" width="text">
      <Heading level={1}>Gallery</Heading>
      <Text variant="lead">
        Every shared component and variant. Every block is a Stack in one Section.
      </Text>
      <TypeSamples />
      <ActionSamples />
      <SurfaceSamples />
      <FormSamples />
    </Section>
  );
}
