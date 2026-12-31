# App Store images

Every image on the App Store page, in all 35 languages: iPhone, iPad, iPhone Duo (unfolded and closed), Apple Watch, the page header and the search result image. The app screens in them are real captures from a demo version with fixed times and data.

Needs Xcode with an iPhone Duo simulator, Google Chrome, Node 22 or later, and `bundle install` for uploading. Everything it makes goes to `build/store-images/`, which git ignores.

## Changing a caption, a colour or the layout

Captions are in `captions.json` (a `|` forces a line break), the design is in `render.mjs`.

```bash
node tools/store-images/render.mjs all              # or: nl,de phone,watch
node tools/store-images/sheet.mjs all phone build/store-images/phone.png 330 3
```

`render.mjs` prints `SMALL` when a caption had to shrink a lot; shorten that one. `sheet.mjs` puts the images side by side with the App Store's own spacing, so look there to see whether devices line up.

## When the app itself changed

```bash
bash tools/store-images/capture.sh build            # the app with demo.patch applied, in a copy
bash tools/store-images/capture.sh devices          # creates and prepares the simulators
bash tools/store-images/capture.sh shoot phone all  # also: ipad, watch, outer, inner
bash tools/store-images/capture.sh clean            # deletes those simulators and the copy
```

The iPhone Duo has to be closed for `outer` and unfolded for `inner`. There is no command for that: use the fold control of the Simulator window. A capture with the wrong screen size stops with an error. Different kinds can run at the same time. If `demo.patch` no longer applies, redo its changes by hand in `build/store-images/demo` and save the new difference.

## Devices that continue on the next image

The App Store shows screenshots 228 points wide with 10 points between them. `GAP` in `render.mjs` keeps that strip free: the images are cut from one wide picture and the strip between two images is left out. Always position with `O(i)`, the left edge of image `i`, and never place images directly against each other. Arabic and Hebrew are mirrored, in the opposite order.

## Uploading

The version must exist in App Store Connect and still be editable. Set `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_PATH`; never put them in this folder.

```bash
bundle exec ruby tools/store-images/upload.rb 1.2.1 apply
bundle exec ruby tools/store-images/upload.rb 1.2.1 check
```

`apply` skips what is already there, so it can be run again after an interruption. `check` compares every image with the local file. Both accept store languages and a part, for example `apply nl-NL,de-DE screenshots` or `apply all store`. Other English pages use the American images, and Canadian French uses the French ones.
