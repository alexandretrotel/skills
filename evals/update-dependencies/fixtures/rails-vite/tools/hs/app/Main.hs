module Main (main) where

import qualified Data.Text as T
import qualified Data.Text.IO as TIO

slugify :: T.Text -> T.Text
slugify = T.intercalate (T.pack "-") . T.words . T.toLower

main :: IO ()
main = TIO.interact (T.unlines . map slugify . T.lines)
