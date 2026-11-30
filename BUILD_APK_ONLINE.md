# Build the test APK online (no Flutter installation on your PC)

This project includes a GitHub Actions workflow that builds a test APK in GitHub's cloud.

## Steps

1. Sign in or create a free GitHub account at https://github.com.
2. Create a new repository. Name it `paete-food-delivery` and choose **Private**.
3. On the new repository page, choose **Add file → Upload files**.
4. Open this ZIP on your PC and upload the contents of the `paete_food_delivery` folder (not the outer folder itself). Make sure `.github/workflows/build-apk.yml` is included. GitHub may hide `.github`; if it does, use GitHub's web editor to create `.github/workflows/build-apk.yml` and paste the workflow from this project.
5. Commit the files to the `main` branch.
6. Open the repository's **Actions** tab. Select **Build Paete Food Delivery APK**, then click **Run workflow** if it has not started automatically.
7. Wait for the workflow to finish with a green check.
8. Open that completed run, scroll to **Artifacts**, and download `paete-food-delivery-test-apk`.
9. Extract the downloaded artifact ZIP. Inside is `app-release.apk`. Send it to your Android phone and install it. You may need to allow installation from that file app.

## Notes

- This is a test build of the current starter UI, not a finished ordering/delivery app.
- No Supabase credentials are included, so it opens the app's setup/placeholder experience.
- The workflow runs `flutter analyze` before building. If it finds a code issue, the build will stop and show a log in Actions.
- GitHub's free Actions usage is subject to account limits.
