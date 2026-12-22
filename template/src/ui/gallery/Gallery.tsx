import { ActionSamples } from "./ActionSamples";
import { ChoiceSamples } from "./ChoiceSamples";
import { DataSamples } from "./DataSamples";
import { FeedbackSamples } from "./FeedbackSamples";
import { FormSamples } from "./FormSamples";
import { GalleryShell } from "./GalleryShell";
import { StateSamples } from "./StateSamples";
import { SubmitSamples } from "./SubmitSamples";
import { SurfaceSamples } from "./SurfaceSamples";
import { TypeSamples } from "./TypeSamples";

/**
 * Every ui component with every variant, on one page (gallery.html). A new component or variant lands in one of these
 * sample groups in the same change (`just ui-check` fails otherwise). Design choices are made by looking at this page.
 */
export function Gallery() {
  return (
    <GalleryShell>
      <TypeSamples />
      <ActionSamples />
      <SurfaceSamples />
      <FeedbackSamples />
      <StateSamples />
      <DataSamples />
      <FormSamples />
      <SubmitSamples />
      <ChoiceSamples />
    </GalleryShell>
  );
}
